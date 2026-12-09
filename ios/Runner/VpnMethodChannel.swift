import Flutter
import Foundation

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
        // extension + entitlements exist. Stub: report not granted.
        result(false)
      case "startTunnel":
        result(
          FlutterError(
            code: "ne_not_wired",
            message:
              "Packet Tunnel / Network Extension not wired. Entitlement not claimed.",
            details: nil
          )
        )
      case "stopTunnel":
        result(["state": "disconnected", "message": "No active NE session"])
      case "tunnelStatus":
        result([
          "state": "disconnected",
          "message": "NE Packet Tunnel stub — entitlement pending",
        ])
      case "getDataDir":
        result(Self.applicationSupportPath())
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
