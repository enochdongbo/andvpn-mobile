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
/// Drop this file into an Xcode Packet Tunnel extension target (see README).
class PacketTunnelProvider: NEPacketTunnelProvider {
  private let log = OSLog(subsystem: "com.andgroupco.andvpn", category: "PacketTunnel")

  /// Reserved for App Group config / engine paths once the target is wired.
  /// Example group: `group.com.andgroupco.andvpn` (see entitlements.example).
  private static let appGroupId = "group.com.andgroupco.andvpn"

  override func startTunnel(
    options: [String: NSObject]?,
    completionHandler: @escaping (Error?) -> Void
  ) {
    os_log(
      "startTunnel options=%{public}@ group=%{public}@",
      log: log,
      type: .info,
      String(describing: options),
      Self.appGroupId
    )

    let settings = Self.buildNetworkSettings()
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
    // Future: status / traffic stats between Runner and extension via App Group.
    // Echo a tiny ACK so wire-up tests can prove IPC once the target exists.
    var reply = Data("ne_stub".utf8)
    if !messageData.isEmpty {
      reply.append(messageData.prefix(32))
    }
    completionHandler?(reply)
  }

  /// Intentional non-default IPv4 route + DNS — mirrors Android until an engine owns packets.
  static func buildNetworkSettings() -> NEPacketTunnelNetworkSettings {
    let settings = NEPacketTunnelNetworkSettings(tunnelRemoteAddress: "127.0.0.1")
    settings.mtu = 1500

    let ipv4 = NEIPv4Settings(addresses: ["10.7.0.2"], subnetMasks: ["255.255.255.255"])
    ipv4.includedRoutes = [
      NEIPv4Route(destinationAddress: "10.7.0.0", subnetMask: "255.255.255.0"),
    ]
    // Do **not** add defaultRoute until engine + entitlement are real.
    settings.ipv4Settings = ipv4

    let dns = NEDNSSettings(servers: ["1.1.1.1"])
    settings.dnsSettings = dns
    return settings
  }
}
