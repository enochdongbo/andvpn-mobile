import NetworkExtension

/// Stub Packet Tunnel provider — **not** production, **not** App Store ready.
///
/// Drop this into an Xcode Network Extension target after entitlements are
/// approved. Engines (Xray / OpenVPN) should run inside this process only,
/// never as a fat multi-arch blob in the Flutter assets folder.
class PacketTunnelProvider: NEPacketTunnelProvider {
  override func startTunnel(
    options: [String: NSObject]?,
    completionHandler: @escaping (Error?) -> Void
  ) {
    // TODO: establish settings + start ABI-matched engine.
    let error = NSError(
      domain: "com.andgroupco.andvpn",
      code: 1,
      userInfo: [
        NSLocalizedDescriptionKey:
          "Packet Tunnel stub — engine not wired; entitlement not claimed done.",
      ]
    )
    completionHandler(error)
  }

  override func stopTunnel(
    with reason: NEProviderStopReason,
    completionHandler: @escaping () -> Void
  ) {
    completionHandler()
  }
}
