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
class PacketTunnelProvider: NEPacketTunnelProvider {
  private let log = OSLog(subsystem: "com.andgroupco.andvpn", category: "PacketTunnel")

  override func startTunnel(
    options: [String: NSObject]?,
    completionHandler: @escaping (Error?) -> Void
  ) {
    let settings = NEPacketTunnelNetworkSettings(tunnelRemoteAddress: "127.0.0.1")
    settings.mtu = 1500

    let ipv4 = NEIPv4Settings(addresses: ["10.7.0.2"], subnetMasks: ["255.255.255.255"])
    // Intentional non-default route only — mirrors Android until engine owns packets.
    ipv4.includedRoutes = [NEIPv4Route(destinationAddress: "10.7.0.0", subnetMask: "255.255.255.0")]
    settings.ipv4Settings = ipv4

    let dns = NEDNSSettings(servers: ["1.1.1.1"])
    settings.dnsSettings = dns

    setTunnelNetworkSettings(settings) { [weak self] error in
      if let error = error {
        os_log("setTunnelNetworkSettings failed: %{public}@", log: self?.log ?? .default, type: .error, error.localizedDescription)
        completionHandler(error)
        return
      }

      // Settings applied for structure parity — still no engine / packet path.
      let blocked = NSError(
        domain: "com.andgroupco.andvpn",
        code: 1,
        userInfo: [
          NSLocalizedDescriptionKey:
            "Packet Tunnel scaffold only — engine not wired; Network Extension entitlement not claimed. See docs/APPLE_NETWORK_EXTENSION.md.",
        ]
      )
      os_log("Refusing connected state without engine + entitlement", log: self?.log ?? .default, type: .info)
      completionHandler(blocked)
    }
  }

  override func stopTunnel(
    with reason: NEProviderStopReason,
    completionHandler: @escaping () -> Void
  ) {
    completionHandler()
  }

  override func handleAppMessage(_ messageData: Data, completionHandler: ((Data?) -> Void)?) {
    // Future: status / traffic stats between Runner and extension via App Group.
    completionHandler?(nil)
  }
}
