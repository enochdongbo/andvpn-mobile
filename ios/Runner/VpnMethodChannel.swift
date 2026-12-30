import Flutter
import Foundation
import NetworkExtension
import UIKit

/// MethodChannel bridge for iOS VPN manager and tunnel lifecycle.
///
/// WireGuard and V2Ray run in the Packet Tunnel extension, IKEv2 in iOS itself.
/// See `docs/APPLE_NETWORK_EXTENSION.md`, `docs/IOS_XCODE_SETUP.md`, and
/// `ios/PacketTunnelStub/`.
enum VpnMethodChannel {
  static let name = "com.andgroupco.andvpn/vpn"
  static let providerBundleId = "com.ekddigital.andvpn.tunnel"

  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: name, binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "requestVpnPermission":
        Self.loadOrCreateManager { manager, error in
          guard manager != nil, error == nil else {
            Self.respond(result, Self.permissionError(error))
            return
          }
          Self.respond(result, true)
        }
      case "startTunnel":
        guard let args = call.arguments as? [String: Any] else {
          result(
            FlutterError(code: "bad_args", message: "Tunnel configuration is required.", details: nil)
          )
          return
        }
        if (args["protocol"] as? String)?.uppercased() == "IPSEC" {
          Self.stopPacketTunnel {
            Ikev2Vpn.prepare(config: args["config"] as? String ?? "") { error in
              DispatchQueue.main.async {
                if let error {
                  result(Self.startError(error))
                } else {
                  Self.startTunnel(Ikev2Vpn.connection, options: nil, result: result)
                }
              }
            }
          }
          return
        }
        Ikev2Vpn.connection.stopVPNTunnel()
        Self.loadOrCreateManager { manager, error in
          DispatchQueue.main.async {
            guard let manager, error == nil else {
              result(Self.startError(error))
              return
            }
            Self.startTunnel(
              manager.connection, options: Self.startOptions(from: args), result: result)
          }
        }
      case "stopTunnel":
        Ikev2Vpn.connection.stopVPNTunnel()
        Self.loadManager { manager, error in
          if let error {
            Self.respond(
              result,
              FlutterError(
                code: "vpn_manager_load_failed",
                message: error.localizedDescription,
                details: nil
              )
            )
            return
          }
          guard let manager else {
            Self.respond(result, ["state": "disconnected", "mode": "ne_packet_tunnel"])
            return
          }
          manager.connection.stopVPNTunnel()
          Self.respond(result, Self.statusPayload(for: manager.connection))
        }
      case "tunnelStatus":
        if [.connected, .connecting, .reasserting].contains(Ikev2Vpn.connection.status) {
          result(Self.statusPayload(for: Ikev2Vpn.connection))
          return
        }
        Self.loadManager { manager, error in
          if let error {
            Self.respond(
              result,
              FlutterError(
                code: "vpn_manager_load_failed",
                message: error.localizedDescription,
                details: nil
              )
            )
            return
          }
          guard let manager else {
            Self.respond(result, [
              "state": "disconnected",
              "mode": "ne_packet_tunnel",
              "providerBundleId": Self.providerBundleId,
            ])
            return
          }
          Self.respond(result, Self.statusPayload(for: manager.connection))
        }
      case "getDataDir":
        result(Self.applicationSupportPath())
      case "getTrafficStats":
        Self.loadManager { manager, _ in
          Self.trafficStats(manager, result: result)
        }
      case "openExternal":
        guard
          let args = call.arguments as? [String: Any],
          let urlString = args["url"] as? String,
          let url = URL(string: urlString)
        else {
          result(
            FlutterError(code: "bad_args", message: "url required", details: nil)
          )
          return
        }
        UIApplication.shared.open(url, options: [:]) { ok in
          result(ok)
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Says why the VPN could not be set up, so the app can say it too.
  private static func permissionError(_ error: Error?) -> FlutterError {
    var code = "vpn_manager_setup_failed"
    #if targetEnvironment(simulator)
      // The Simulator has no VPN service: saving a configuration always fails.
      code = "vpn_simulator"
    #else
      // What iOS returns when "Don't Allow" is tapped.
      if let error = error as NSError?, error.domain == NEVPNErrorDomain,
        error.code == NEVPNError.Code.configurationReadWriteFailed.rawValue
      {
        code = "vpn_permission_denied"
      }
    #endif
    return FlutterError(
      code: code,
      message: error?.localizedDescription ?? "Could not configure the VPN manager.",
      details: nil
    )
  }

  static func loadOrCreateManager(
    completion: @escaping (NETunnelProviderManager?, Error?) -> Void
  ) {
    NETunnelProviderManager.loadAllFromPreferences { managers, error in
      if let error {
        completion(nil, error)
        return
      }
      let manager = managers?.first(where: Self.isAndVpnManager) ?? NETunnelProviderManager()
      let proto = manager.protocolConfiguration as? NETunnelProviderProtocol
        ?? NETunnelProviderProtocol()
      proto.providerBundleIdentifier = providerBundleId
      proto.serverAddress = "AndVPN"
      // Nothing about the profile is saved here; see startOptions.
      proto.providerConfiguration = nil
      manager.protocolConfiguration = proto
      manager.localizedDescription = "AndVPN"
      manager.isEnabled = true
      manager.saveToPreferences { saveError in
        if let saveError {
          completion(nil, saveError)
          return
        }
        manager.loadFromPreferences { loadError in
          completion(loadError == nil ? manager : nil, loadError)
        }
      }
    }
  }

  private static func respond(_ result: @escaping FlutterResult, _ value: Any) {
    DispatchQueue.main.async { result(value) }
  }

  private static func loadManager(
    completion: @escaping (NETunnelProviderManager?, Error?) -> Void
  ) {
    NETunnelProviderManager.loadAllFromPreferences { managers, error in
      if let error {
        completion(nil, error)
        return
      }
      completion(managers?.first(where: Self.isAndVpnManager), nil)
    }
  }

  private static func isAndVpnManager(_ manager: NETunnelProviderManager) -> Bool {
    (manager.protocolConfiguration as? NETunnelProviderProtocol)?
      .providerBundleIdentifier == providerBundleId
  }

  /// The profile goes to the extension with the start request only.
  private static func startOptions(from args: [String: Any]) -> [String: NSObject] {
    var options: [String: NSObject] = [:]
    for key in ["protocol", "config", "xrayConfig", "endpoint", "dnsServer"] {
      if let value = args[key] as? String { options[key] = value as NSString }
    }
    if let port = args["port"] as? Int { options["port"] = port as NSNumber }
    return options
  }

  private static func startError(_ error: Error?) -> FlutterError {
    FlutterError(
      code: "vpn_start_failed",
      message: error?.localizedDescription ?? "Could not configure the VPN manager.",
      details: nil)
  }

  private static func stopPacketTunnel(_ done: @escaping () -> Void) {
    loadManager { manager, _ in
      manager?.connection.stopVPNTunnel()
      done()
    }
  }

  private static func trafficStats(
    _ manager: NETunnelProviderManager?, result: @escaping FlutterResult
  ) {
    guard let session = manager?.connection as? NETunnelProviderSession,
      session.status == .connected
    else {
      respond(result, ["available": false])
      return
    }
    do {
      try session.sendProviderMessage(Data("traffic".utf8)) { data in
        let stats =
          data.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]
        respond(
          result,
          stats.map { $0.merging(["available": true]) { old, _ in old } } ?? ["available": false])
      }
    } catch {
      respond(result, ["available": false])
    }
  }

  private static func startTunnel(
    _ connection: NEVPNConnection,
    options: [String: NSObject]?,
    result: @escaping FlutterResult
  ) {
    var observer: NSObjectProtocol?
    var timeout: DispatchWorkItem?
    var completed = false

    let finish: (Any) -> Void = { value in
      guard !completed else { return }
      completed = true
      if let observer {
        NotificationCenter.default.removeObserver(observer)
      }
      timeout?.cancel()
      DispatchQueue.main.async { result(value) }
    }

    observer = NotificationCenter.default.addObserver(
      forName: .NEVPNStatusDidChange,
      object: connection,
      queue: .main
    ) { _ in
      switch connection.status {
      case .connected:
        finish(statusPayload(for: connection))
      case .disconnected, .invalid:
        var payload = statusPayload(for: connection)
        payload["state"] = "failed"
        payload["message"] = "The connection stopped before it was ready."
        // iOS 16 and later can say why.
        if #available(iOS 16.0, *) {
          connection.fetchLastDisconnectError { error in
            if let error { payload["message"] = error.localizedDescription }
            finish(payload)
          }
        } else {
          finish(payload)
        }
      default:
        break
      }
    }

    let timeoutWork = DispatchWorkItem {
      connection.stopVPNTunnel()
      finish([
        "state": "failed",
        "message": "Timed out waiting for the server.",
        "mode": "ne_packet_tunnel",
        "providerBundleId": providerBundleId,
      ])
    }
    timeout = timeoutWork
    DispatchQueue.main.asyncAfter(deadline: .now() + 30, execute: timeoutWork)

    do {
      try connection.startVPNTunnel(options: options)
    } catch {
      finish(
        FlutterError(
          code: "vpn_start_failed",
          message: error.localizedDescription,
          details: nil
        )
      )
    }
  }

  private static func statusPayload(for connection: NEVPNConnection) -> [String: Any] {
    var payload: [String: Any] = [
      "mode": "ne_packet_tunnel",
      "platform": "ios",
      "providerBundleId": providerBundleId,
    ]
    switch connection.status {
    case .invalid:
      payload["state"] = "failed"
      payload["message"] = "Packet Tunnel configuration is unavailable."
    case .disconnected:
      payload["state"] = "disconnected"
      payload["message"] = "Packet Tunnel is disconnected."
    case .connecting, .reasserting:
      payload["state"] = "connecting"
    case .connected:
      payload["state"] = "connected"
    case .disconnecting:
      payload["state"] = "disconnecting"
    @unknown default:
      payload["state"] = "failed"
      payload["message"] = "Unknown Packet Tunnel state."
    }
    return payload
  }

  private static func applicationSupportPath() -> String {
    let urls = FileManager.default.urls(
      for: .applicationSupportDirectory,
      in: .userDomainMask
    )
    let base = urls.first ?? FileManager.default.temporaryDirectory
    let dir = base.appendingPathComponent("AndVPN", isDirectory: true)
    try? FileManager.default.createDirectory(
      at: dir,
      withIntermediateDirectories: true
    )
    return dir.path
  }
}
