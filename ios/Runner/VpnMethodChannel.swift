import Flutter
import Foundation
import NetworkExtension
import UIKit

/// MethodChannel skeleton for iOS VPN permission / tunnel lifecycle.
///
/// Does **not** claim Network Extension entitlement approval or App Store readiness.
/// See `docs/APPLE_NETWORK_EXTENSION.md`, `docs/IOS_XCODE_SETUP.md`, and
/// `ios/PacketTunnelStub/`.
enum VpnMethodChannel {
  static let name = "com.andgroupco.andvpn/vpn"
  /// Must match the Packet Tunnel extension App ID once wired in Xcode.
  static let providerBundleId = "com.andgroupco.andvpnMobile.packet-tunnel"
  static let appGroupId = "group.com.andgroupco.andvpn"

  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: name, binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "requestVpnPermission":
        // Real flow: loadOrCreateManager → saveToPreferences → loadFromPreferences
        // → prompt user. Until the NE target + entitlements exist, report false so
        // Flutter shows the honest iOS NE-pending message (not a user denial).
        result(false)
      case "startTunnel":
        // Scaffold writes App Group prefs when available, then returns fail-closed.
        if let args = call.arguments as? [String: Any] {
          Self.writeSharedTunnelPrefs(from: args)
        }
        result(
          FlutterError(
            code: "ne_not_wired",
            message:
              "Packet Tunnel / Network Extension not wired. Entitlement not claimed. See docs/APPLE_NETWORK_EXTENSION.md.",
            details: [
              "mode": "stub",
              "platform": "ios",
              "blocker": "ne_not_wired",
              "providerBundleId": Self.providerBundleId,
              "appGroup": Self.appGroupId,
              "next": "Wire AndVpnPacketTunnel target + NETunnelProviderManager (docs/IOS_XCODE_SETUP.md)",
            ]
          )
        )
      case "stopTunnel":
        result([
          "state": "disconnected",
          "message": "No active NE session",
          "mode": "stub",
        ])
      case "tunnelStatus":
        result([
          "state": "disconnected",
          "message": "NE Packet Tunnel stub — entitlement pending",
          "mode": "stub",
          "platform": "ios",
          "blocker": "ne_not_wired",
          "providerBundleId": Self.providerBundleId,
        ])
      case "getDataDir":
        result(Self.applicationSupportPath())
      case "getTrafficStats":
        // NE not wired — honest stub zeros (mirrors Android until counters exist).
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

  /// Persist tunnel prefs into the App Group so the extension can read them later.
  /// No-op when the group is not provisioned yet (expected on this scaffold).
  private static func writeSharedTunnelPrefs(from args: [String: Any]) {
    guard let defaults = UserDefaults(suiteName: appGroupId) else { return }
    if let dns = args["dnsServer"] as? String {
      defaults.set(dns, forKey: "dnsServer")
    }
    if let enforce = args["enforceRoutes"] as? Bool {
      defaults.set(enforce, forKey: "enforceRoutes")
    }
    if let protocolName = args["protocol"] as? String {
      defaults.set(protocolName, forKey: "protocol")
    }
    if let endpoint = args["endpoint"] as? String {
      defaults.set(endpoint, forKey: "endpoint")
    }
    if let port = args["port"] as? Int {
      defaults.set(port, forKey: "port")
    }
    defaults.set(providerBundleId, forKey: "providerBundleId")
    defaults.synchronize()
  }

  /// Template for the real NETunnelProviderManager path (Mac + entitlement).
  /// Kept as a documented helper — **not** called from the stub handlers above.
  static func loadOrCreateManager(
    completion: @escaping (NETunnelProviderManager?, Error?) -> Void
  ) {
    NETunnelProviderManager.loadAllFromPreferences { managers, error in
      if let error {
        completion(nil, error)
        return
      }
      let manager = managers?.first ?? NETunnelProviderManager()
      let proto = NETunnelProviderProtocol()
      proto.providerBundleIdentifier = providerBundleId
      proto.serverAddress = "AndVPN"
      manager.protocolConfiguration = proto
      manager.localizedDescription = "AndVPN"
      manager.isEnabled = true
      completion(manager, nil)
    }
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
