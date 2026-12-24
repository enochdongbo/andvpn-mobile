import Foundation
import Network
import NetworkExtension
import WireGuardKit
import WireGuardKitC
import WireGuardKitGo

/// Runs WireGuard, disguised WireGuard (AmneziaWG) and V2Ray (Xray) on iOS.
///
/// The app passes the profile in the start options, so its keys are not saved
/// in the system VPN settings. "Connected" is reported only after the server
/// has answered.
class PacketTunnelProvider: NEPacketTunnelProvider {
  private enum Engine {
    case wireGuard(WireGuardAdapter)
    case xray
  }

  private var engine: Engine?

  private static let handshakeWait: TimeInterval = 14
  private static let serverWait: TimeInterval = 10
  /// iOS stops a tunnel that uses more than about 50 MB.
  private static let xrayMemoryLimit: Int64 = 30 * 1024 * 1024

  // MARK: - Lifecycle

  override func startTunnel(
    options: [String: NSObject]?,
    completionHandler: @escaping (Error?) -> Void
  ) {
    guard let type = options?["protocol"] as? String else {
      completionHandler(Self.failure("Open AndVPN and tap Connect."))
      return
    }
    switch type.uppercased() {
    case "WIREGUARD", "AMNEZIAWG":
      startWireGuard(options?["config"] as? String ?? "", completionHandler)
    case "V2RAY":
      startXray(options ?? [:], completionHandler)
    default:
      completionHandler(Self.failure("\(type) engine is not installed."))
    }
  }

  override func stopTunnel(
    with reason: NEProviderStopReason,
    completionHandler: @escaping () -> Void
  ) {
    stopEngine(completionHandler)
  }

  private func stopEngine(_ done: @escaping () -> Void) {
    let running = engine
    engine = nil
    switch running {
    case .wireGuard(let adapter):
      adapter.stop { _ in done() }
    case .xray:
      _ = Self.goError(LibXrayStopXray())
      done()
    case nil:
      done()
    }
  }

  override func handleAppMessage(_ messageData: Data, completionHandler: ((Data?) -> Void)?) {
    guard case .wireGuard(let adapter) = engine else {
      completionHandler?(nil)
      return
    }
    adapter.getRuntimeConfiguration { text in
      let stats = Self.peerStats(text)
      let reply: [String: Any] = ["rxBytes": stats.received, "txBytes": stats.sent]
      completionHandler?(try? JSONSerialization.data(withJSONObject: reply))
    }
  }

  // MARK: - WireGuard

  private func startWireGuard(_ text: String, _ done: @escaping (Error?) -> Void) {
    let configuration: TunnelConfiguration
    do {
      configuration = try WireGuardConfigurationParser.parse(text)
    } catch {
      done(error)
      return
    }
    let adapter = WireGuardAdapter(with: self) { _, _ in }
    engine = .wireGuard(adapter)
    adapter.start(tunnelConfiguration: configuration) { [weak self] error in
      guard let self else { return }
      if let error {
        self.engine = nil
        done(Self.failure("WireGuard could not start (\(error))."))
        return
      }
      self.waitForHandshake(
        adapter, until: Date().addingTimeInterval(Self.handshakeWait), done)
    }
  }

  private func waitForHandshake(
    _ adapter: WireGuardAdapter, until deadline: Date, _ done: @escaping (Error?) -> Void
  ) {
    adapter.getRuntimeConfiguration { [weak self] text in
      guard let self else { return }
      let stats = Self.peerStats(text)
      if stats.handshake > 0 {
        done(nil)
      } else if Date() >= deadline {
        self.stopEngine { done(Self.failure("WireGuard peer handshake timed out.")) }
      } else {
        DispatchQueue.global().asyncAfter(deadline: .now() + 0.3) {
          self.waitForHandshake(adapter, until: deadline, done)
        }
      }
    }
  }

  static func peerStats(_ text: String?) -> (handshake: Int64, received: Int64, sent: Int64) {
    var stats: (handshake: Int64, received: Int64, sent: Int64) = (0, 0, 0)
    for line in (text ?? "").split(separator: "\n") {
      let parts = line.split(separator: "=", maxSplits: 1)
      guard parts.count == 2, let value = Int64(parts[1]) else { continue }
      switch parts[0] {
      case "last_handshake_time_sec": stats.handshake = max(stats.handshake, value)
      case "rx_bytes": stats.received += value
      case "tx_bytes": stats.sent += value
      default: break
      }
    }
    return stats
  }

  // MARK: - V2Ray

  private func startXray(_ options: [String: NSObject], _ done: @escaping (Error?) -> Void) {
    guard let json = options["xrayConfig"] as? String,
      let host = options["endpoint"] as? String, !host.isEmpty,
      let portNumber = options["port"] as? Int,
      let port = Network.NWEndpoint.Port(rawValue: UInt16(clamping: portNumber)), portNumber > 0
    else {
      done(Self.failure("Import a complete V2Ray profile from your AndVPN account."))
      return
    }
    checkServer(host: host, port: port) { [weak self] reachable in
      guard let self else { return }
      guard reachable else {
        done(Self.failure("V2Ray timed out waiting for the server."))
        return
      }
      let dns = options["dnsServer"] as? String ?? ""
      self.setTunnelNetworkSettings(Self.xraySettings(dns: dns)) { error in
        if let error {
          done(error)
          return
        }
        done(self.runXray(json))
      }
    }
  }

  /// Opens a plain connection to the server before any traffic is sent there.
  private func checkServer(
    host: String, port: Network.NWEndpoint.Port, _ done: @escaping (Bool) -> Void
  ) {
    let queue = DispatchQueue(label: "com.andgroupco.andvpn.server-check")
    let connection = NWConnection(host: Network.NWEndpoint.Host(host), port: port, using: .tcp)
    var finished = false
    let finish: (Bool) -> Void = { reachable in
      guard !finished else { return }
      finished = true
      connection.cancel()
      done(reachable)
    }
    connection.stateUpdateHandler = { state in
      switch state {
      case .ready: finish(true)
      case .failed: finish(false)
      default: break
      }
    }
    connection.start(queue: queue)
    queue.asyncAfter(deadline: .now() + Self.serverWait) { finish(false) }
  }

  private func runXray(_ json: String) -> Error? {
    guard let descriptor = Self.tunnelFileDescriptor() else {
      return Self.failure("V2Ray could not open the tunnel.")
    }
    // Xray reads its configuration from a file; it is removed straight after.
    let folder = FileManager.default.temporaryDirectory
    let file = folder.appendingPathComponent(UUID().uuidString + ".json")
    defer { try? FileManager.default.removeItem(at: file) }
    do {
      try Data(json.utf8).write(
        to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    } catch {
      return Self.failure("V2Ray could not read its settings.")
    }
    AndVpnSetXrayTunnel(descriptor)
    if let message = Self.goError(LibXrayRunXray(folder.path, file.path, Self.xrayMemoryLimit)) {
      return Self.failure("V2Ray could not start: \(message)")
    }
    engine = .xray
    return nil
  }

  private static func xraySettings(dns: String) -> NEPacketTunnelNetworkSettings {
    let settings = NEPacketTunnelNetworkSettings(tunnelRemoteAddress: "127.0.0.1")
    settings.mtu = 1500
    let ipv4 = NEIPv4Settings(addresses: ["10.7.0.2"], subnetMasks: ["255.255.255.0"])
    ipv4.includedRoutes = [.default()]
    settings.ipv4Settings = ipv4
    // Without this, IPv6 traffic would leave outside the tunnel.
    let ipv6 = NEIPv6Settings(addresses: ["fd00:7::2"], networkPrefixLengths: [64])
    ipv6.includedRoutes = [.default()]
    settings.ipv6Settings = ipv6
    let resolver = NEDNSSettings(servers: [dns.isEmpty ? "1.1.1.1" : dns])
    resolver.matchDomains = [""]
    settings.dnsSettings = resolver
    return settings
  }

  // MARK: - Helpers

  private static func failure(_ message: String) -> NSError {
    NSError(
      domain: "com.andgroupco.andvpn", code: 1,
      userInfo: [NSLocalizedDescriptionKey: message])
  }

  /// Takes ownership of a string returned by Go. Empty means success.
  private static func goError(_ pointer: UnsafeMutablePointer<CChar>?) -> String? {
    guard let pointer else { return nil }
    defer { free(pointer) }
    let text = String(cString: pointer)
    return text.isEmpty ? nil : text
  }

  /// The system does not hand out the tunnel's descriptor, so find it, as
  /// WireGuardKit does.
  private static func tunnelFileDescriptor() -> Int32? {
    var info = ctl_info()
    withUnsafeMutablePointer(to: &info.ctl_name) {
      $0.withMemoryRebound(to: CChar.self, capacity: MemoryLayout.size(ofValue: $0.pointee)) {
        _ = strcpy($0, "com.apple.net.utun_control")
      }
    }
    for descriptor: Int32 in 0...1024 {
      var address = sockaddr_ctl()
      var length = socklen_t(MemoryLayout.size(ofValue: address))
      let found = withUnsafeMutablePointer(to: &address) {
        $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
          getpeername(descriptor, $0, &length)
        }
      }
      guard found == 0, address.sc_family == AF_SYSTEM else { continue }
      if info.ctl_id == 0, ioctl(descriptor, CTLIOCGINFO, &info) != 0 { continue }
      if address.sc_id == info.ctl_id { return descriptor }
    }
    return nil
  }
}
