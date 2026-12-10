import Flutter
import Foundation
import NetworkExtension
import UIKit

/// MethodChannel bridge for iOS VPN manager and tunnel lifecycle.
///
/// Does **not** claim Network Extension entitlement approval or App Store readiness.
/// See `docs/APPLE_NETWORK_EXTENSION.md`, `docs/IOS_XCODE_SETUP.md`, and
/// `ios/PacketTunnelStub/`.
enum VpnMethodChannel {
  static let name = "com.andgroupco.andvpn/vpn"
  static let providerBundleId = "com.andgroupco.andvpnMobile.packet-tunnel"

  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: name, binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "requestVpnPermission":
        Self.loadOrCreateManager { manager, error in
          guard manager != nil, error == nil else {
            Self.respond(
              result,
              FlutterError(
                code: "vpn_manager_setup_failed",
                message: error?.localizedDescription ?? "Could not configure the VPN manager.",
                details: nil
              )
            )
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
        Self.loadOrCreateManager(
          providerConfiguration: Self.providerConfiguration(from: args)
        ) { manager, error in
          guard let manager, error == nil else {
            Self.respond(
              result,
              FlutterError(
                code: "vpn_manager_setup_failed",
                message: error?.localizedDescription ?? "Could not configure the VPN manager.",
                details: nil
              )
            )
            return
          }
          DispatchQueue.main.async {
            Self.startTunnel(manager, result: result)
          }
        }
      case "stopTunnel":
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
        // The provider has no packet engine, so no tunnel counters are available.
        result([
          "rxBytes": 0,
          "txBytes": 0,
          "rxRateBps": 0,
          "txRateBps": 0,
          "available": false,
        ])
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

  static func loadOrCreateManager(
    providerConfiguration: [String: Any]? = nil,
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
      if let providerConfiguration {
        proto.providerConfiguration = providerConfiguration
      }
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

  private static func providerConfiguration(from args: [String: Any]) -> [String: Any] {
    var configuration: [String: Any] = [:]
    if let dnsServer = args["dnsServer"] as? String {
      configuration["dnsServer"] = dnsServer
    }
    if let enforceRoutes = args["enforceRoutes"] as? Bool {
      configuration["enforceRoutes"] = enforceRoutes
    }
    if let protocolName = args["protocol"] as? String {
      configuration["protocol"] = protocolName
    }
    if let endpoint = args["endpoint"] as? String {
      configuration["endpoint"] = endpoint
    }
    if let port = args["port"] as? Int {
      configuration["port"] = port
    }
    return configuration
  }

  private static func startTunnel(
    _ manager: NETunnelProviderManager,
    result: @escaping FlutterResult
  ) {
    let connection = manager.connection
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

    if connection.status == .connected {
      finish(statusPayload(for: connection))
      return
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
        if payload["message"] == nil {
          payload["message"] = "Packet Tunnel stopped before connecting."
        }
        finish(payload)
      default:
        break
      }
    }

    let timeoutWork = DispatchWorkItem {
      connection.stopVPNTunnel()
      finish([
        "state": "failed",
        "message": "Timed out waiting for the Packet Tunnel to connect.",
        "mode": "ne_packet_tunnel",
        "providerBundleId": providerBundleId,
      ])
    }
    timeout = timeoutWork
    DispatchQueue.main.asyncAfter(deadline: .now() + 30, execute: timeoutWork)

    do {
      try connection.startVPNTunnel(options: nil)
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
