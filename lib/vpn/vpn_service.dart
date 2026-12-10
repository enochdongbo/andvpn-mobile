import 'openvpn_engine.dart';
import 'vpn_engine.dart';
import 'vpn_platform.dart';
import 'xray_engine.dart';

/// Facade over engines + platform VPN permission / tunnel lifecycle.
///
/// Platform channel: `com.andgroupco.andvpn/vpn`
/// - Android: permission + TUN; engine process when binary dropped
/// - iOS: NE manager/extension wired; Packet Tunnel entitlement + engine still pending
class VpnService {
  VpnService({
    VpnPlatform? platform,
    XrayEngine? xray,
    OpenVpnEngine? openvpn,
  }) : this._(platform ?? VpnPlatform(), xray, openvpn);

  VpnService._(this._platform, XrayEngine? xray, OpenVpnEngine? openvpn)
      : _xray = xray ?? XrayEngine(platform: _platform),
        _openvpn = openvpn ?? OpenVpnEngine(platform: _platform);

  final VpnPlatform _platform;
  final XrayEngine _xray;
  final OpenVpnEngine _openvpn;

  VpnPlatform get platform => _platform;

  VpnEngine engineFor(String protocol) {
    switch (protocol.toUpperCase()) {
      case 'OPENVPN':
        return _openvpn;
      case 'V2RAY':
      case 'XRAY':
      default:
        return _xray;
    }
  }

  /// Prepares OS VPN authorization (Android VpnService.prepare / iOS NE manager).
  Future<bool> requestVpnPermission() => _platform.requestVpnPermission();

  /// Starts the native tunnel (Android TUN / iOS Packet Tunnel provider).
  Future<Map<String, dynamic>> startNativeTunnel({
    required String protocol,
    required String config,
    required String endpoint,
    required int port,
  }) {
    return _platform.startTunnel(
      protocol: protocol,
      config: config,
      endpoint: endpoint,
      port: port,
    );
  }

  Future<Map<String, dynamic>> stopNativeTunnel() => _platform.stopTunnel();

  /// End-to-end connect: engine → MethodChannel → native TUN (Android).
  Future<VpnStatus> connect({
    required String protocol,
    required String config,
    required String endpoint,
    required int port,
    Map<String, dynamic>? extras,
  }) {
    return engineFor(protocol).connect(
      config: config,
      endpoint: endpoint,
      port: port,
      extras: extras,
    );
  }

  Future<VpnStatus> disconnect({required String protocol}) {
    return engineFor(protocol).disconnect();
  }

  Future<VpnStatus> status({required String protocol}) {
    return engineFor(protocol).status();
  }

  /// Byte counters from the native tunnel (stub zeros until counters exist).
  Future<Map<String, dynamic>> trafficStats() => _platform.getTrafficStats();
}
