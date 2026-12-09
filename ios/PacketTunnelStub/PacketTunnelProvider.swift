import Foundation
import NetworkExtension
import os.log

/// Packet Tunnel provider scaffold — **not** production / App Store ready.
///
/// Hard blockers (cannot finish in this repo alone):
/// 1. Paid Apple Developer Program + **Network Extension** entitlement approval
/// 2. Xcode NE target + provisioning for Runner + extension App IDs
/// 3. ABI-thinned engine binary inside the extension process
///
/// This stub prepares `NEPacketTunnelNetworkSettings` so the structure matches
/// Android's intentional TUN path, then fails closed until engines + entitlement
/// are wired. Do **not** report connected from Flutter until that lands.
///
/// Drop this file into an Xcode Packet Tunnel extension target
/// (see `docs/IOS_XCODE_SETUP.md`).
class PacketTunnelProvider: NEPacketTunnelProvider {
  private let log = OSLog(subsystem: "com.andgroupco.andvpn", category: "PacketTunnel")

  /// Reserved for App Group config / engine paths once the target is wired.
  /// Example group: `group.com.andgroupco.andvpn` (see entitlements.example).
  private static let appGroupId = "group.com.andgroupco.andvpn"
  private static let providerBundleId = "com.andgroupco.andvpnMobile.packet-tunnel"

  override func startTunnel(
    options: [String: NSObject]?,
    completionHandler: @escaping (Error?) -> Void
  ) {
    os_log(
      "startTunnel options=%{public}@ group=%{public}@ provider=%{public}@",
      log: log,
      type: .info,
      String(describing: options),
      Self.appGroupId,
      Self.providerBundleId
    )

    let prefs = Self.readSharedPrefs()
    let settings = Self.buildNetworkSettings(
      dnsServer: prefs.dnsServer,
      enforceDefaultRoute: prefs.enforceDefaultRoute
    )

    setTunnelNetworkSettings(settings) { [weak self] error in
      guard let self else {
        completionHandler(error)
        return
      }
      if let error {
        os_log(
          "setTunnelNetworkSettings failed: %{public}@",
          log: self.log,
          type: .error,
          error.localizedDescription
        )
        completionHandler(error)
        return
      }

      // Settings applied for structure parity — still no engine / packet path.
      // Intentionally fail closed so the OS does not leave a half-up VPN.
      let blocked = NSError(
        domain: "com.andgroupco.andvpn",
        code: 1,
        userInfo: [
          NSLocalizedDescriptionKey:
            "Packet Tunnel scaffold only — engine not wired; Network Extension entitlement not claimed. See docs/APPLE_NETWORK_EXTENSION.md.",
          "blocker": "ne_scaffold_fail_closed",
          "appGroup": Self.appGroupId,
          "providerBundleId": Self.providerBundleId,
        ]
      )
      os_log(
        "Refusing connected state without engine + entitlement",
        log: self.log,
        type: .info
      )
      completionHandler(blocked)
    }
  }

  override func stopTunnel(
    with reason: NEProviderStopReason,
    completionHandler: @escaping () -> Void
  ) {
    os_log("stopTunnel reason=%{public}d", log: log, type: .info, reason.rawValue)
    setTunnelNetworkSettings(nil) { _ in
      completionHandler()
    }
  }

  override func handleAppMessage(_ messageData: Data, completionHandler: ((Data?) -> Void)?) {
    // Wire-up protocol once Runner ↔ extension IPC exists:
    // request JSON `{"op":"status"|"traffic"}` → reply with stub stats.
    var request: [String: Any] = [:]
    if let obj = try? JSONSerialization.jsonObject(with: messageData),
       let map = obj as? [String: Any] {
      request = map
    }
    let op = (request["op"] as? String) ?? "status"
    let reply: [String: Any] = [
      "ok": true,
      "mode": "stub",
      "op": op,
      "blocker": "ne_scaffold_fail_closed",
      "rxBytes": 0,
      "txBytes": 0,
      "available": false,
      "providerBundleId": Self.providerBundleId,
    ]
    let data = (try? JSONSerialization.data(withJSONObject: reply)) ?? Data("ne_stub".utf8)
    completionHandler?(data)
  }

  // MARK: - Shared prefs / settings builders

  private struct SharedTunnelPrefs {
    var dnsServer: String = "1.1.1.1"
    var enforceDefaultRoute: Bool = false
  }

  /// Best-effort App Group UserDefaults read (nil when group not provisioned).
  private static func readSharedPrefs() -> SharedTunnelPrefs {
    var prefs = SharedTunnelPrefs()
    guard let defaults = UserDefaults(suiteName: appGroupId) else {
      return prefs
    }
    if let dns = defaults.string(forKey: "dnsServer"), !dns.isEmpty {
      prefs.dnsServer = dns
    }
    prefs.enforceDefaultRoute = defaults.bool(forKey: "enforceRoutes")
    return prefs
  }

  /// Intentional non-default IPv4 route + DNS — mirrors Android until an engine owns packets.
  /// Default route is only sketched when `enforceDefaultRoute` is true **and** still must
  /// not be claimed connected without an engine (caller fails closed after apply).
  static func buildNetworkSettings(
    dnsServer: String = "1.1.1.1",
    enforceDefaultRoute: Bool = false
  ) -> NEPacketTunnelNetworkSettings {
    let settings = NEPacketTunnelNetworkSettings(tunnelRemoteAddress: "127.0.0.1")
    settings.mtu = 1500

    let ipv4 = NEIPv4Settings(addresses: ["10.7.0.2"], subnetMasks: ["255.255.255.255"])
    var routes = [
      NEIPv4Route(destinationAddress: "10.7.0.0", subnetMask: "255.255.255.0"),
    ]
    // Documented scaffold only — do **not** leave this route active without an engine.
    if enforceDefaultRoute {
      routes.append(NEIPv4Route.default())
    }
    ipv4.includedRoutes = routes
    settings.ipv4Settings = ipv4

    let dns = NEDNSSettings(servers: [dnsServer.isEmpty ? "1.1.1.1" : dnsServer])
    settings.dnsSettings = dns
    return settings
  }
}
