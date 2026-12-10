import Foundation
import NetworkExtension
import os.log

/// Packet Tunnel provider scaffold — **not** production / App Store ready.
///
/// Remaining blockers:
/// 1. **Network Extension** entitlement approval + matching provisioning profiles
/// 2. ABI-thinned engine binary inside the extension process
///
/// This stub fails before applying network settings until an engine and the
/// required Apple entitlement are in place. Do **not** report connected from
/// Flutter until the packet path is active.
///
/// This file is wired into the Packet Tunnel target
/// (see `docs/IOS_XCODE_SETUP.md`).
class PacketTunnelProvider: NEPacketTunnelProvider {
  private let log = OSLog(subsystem: "com.andgroupco.andvpn", category: "PacketTunnel")

  private static let providerBundleId = "com.andgroupco.andvpnMobile.packet-tunnel"

  override func startTunnel(
    options: [String: NSObject]?,
    completionHandler: @escaping (Error?) -> Void
  ) {
    os_log(
      "startTunnel options=%{public}@ provider=%{public}@",
      log: log,
      type: .info,
      String(describing: options),
      Self.providerBundleId
    )

    let blocked = NSError(
      domain: "com.andgroupco.andvpn",
      code: 1,
      userInfo: [
        NSLocalizedDescriptionKey:
          "Packet Tunnel scaffold only — no packet engine is wired. See docs/APPLE_NETWORK_EXTENSION.md.",
        "blocker": "ne_engine_not_wired",
        "providerBundleId": Self.providerBundleId,
      ]
    )
    os_log("Refusing to apply routes without an engine", log: log, type: .info)
    completionHandler(blocked)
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
      "ok": false,
      "mode": "stub",
      "op": op,
      "blocker": "ne_engine_not_wired",
      "rxBytes": 0,
      "txBytes": 0,
      "available": false,
      "providerBundleId": Self.providerBundleId,
    ]
    let data = (try? JSONSerialization.data(withJSONObject: reply)) ?? Data("ne_stub".utf8)
    completionHandler?(data)
  }

  // MARK: - Shared prefs / settings builders

  /// Network settings template for use only after a packet engine owns traffic.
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
