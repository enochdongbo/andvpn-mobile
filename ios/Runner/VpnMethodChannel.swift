import Flutter
import Foundation
import UIKit

/// MethodChannel skeleton for iOS VPN permission / tunnel lifecycle.
///
/// Does **not** claim Network Extension entitlement approval or App Store readiness.
/// See `docs/APPLE_NETWORK_EXTENSION.md` and `ios/PacketTunnelStub/`.
enum VpnMethodChannel {
  static let name = "com.andgroupco.andvpn/vpn"

  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: name, binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "requestVpnPermission":
        // Real flow loads NETunnelProviderManager after the Packet Tunnel
        // extension + entitlements exist. Stub: report not granted so Flutter
        // can show the honest iOS NE-pending message (not a user denial).
        result(false)
      case "startTunnel":
        result(
          FlutterError(
            code: "ne_not_wired",
            message:
              "Packet Tunnel / Network Extension not wired. Entitlement not claimed. See docs/APPLE_NETWORK_EXTENSION.md.",
            details: [
              "mode": "stub",
              "platform": "ios",
              "blocker": "ne_not_wired",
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
