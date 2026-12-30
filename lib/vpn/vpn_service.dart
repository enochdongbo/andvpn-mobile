import 'openvpn_engine.dart';
import 'native_vpn_engine.dart';
import 'vpn_engine.dart';
import 'vpn_platform.dart';
import 'xray_engine.dart';

/// Facade over engines + platform VPN permission / tunnel lifecycle.
///
/// Platform channel: `com.andgroupco.andvpn/vpn`
/// - Android: permission + protocol-specific native backends
/// - iOS: NE manager/extension wired; Packet Tunnel entitlement + engine still pending
class VpnService {
  VpnService({
    VpnPlatform? platform,
    XrayEngine? xray,
    OpenVpnEngine? openvpn,
  }) : this._(platform ?? VpnPlatform(), xray, openvpn);

  VpnService._(this._platform, XrayEngine? xray, OpenVpnEngine? openvpn)
      : _xray = xray ?? XrayEngine(platform: _platform),
        _openvpn = openvpn ?? OpenVpnEngine(platform: _platform),
        _nativeEngines = {
          'WIREGUARD': NativeVpnEngine(
            id: VpnEngineId.wireguard,
            protocol: 'WIREGUARD',
            platform: _platform,
          ),
          'AMNEZIAWG': NativeVpnEngine(
            id: VpnEngineId.wireguard,
            protocol: 'AMNEZIAWG',
            platform: _platform,
          ),
          'IPSEC': NativeVpnEngine(
            id: VpnEngineId.ipsec,
            protocol: 'IPSEC',
            platform: _platform,
          ),
          'OPENCONNECT': NativeVpnEngine(
            id: VpnEngineId.openconnect,
            protocol: 'OPENCONNECT',
            platform: _platform,
          ),
          'SOFTETHER': NativeVpnEngine(
            id: VpnEngineId.softether,
            protocol: 'SOFTETHER',
            platform: _platform,
          ),
        };

  final VpnPlatform _platform;
  final XrayEngine _xray;
  final OpenVpnEngine _openvpn;
  final Map<String, VpnEngine> _nativeEngines;

  VpnPlatform get platform => _platform;

  VpnEngine engineFor(String protocol) {
    switch (protocol.toUpperCase()) {
      case 'OPENVPN':
        return _openvpn;
      case 'V2RAY':
      case 'XRAY':
      case 'VMESS':
      case 'VLESS':
      case 'SHADOWSOCKS':
      case 'SS':
      case 'SSR':
      case 'TROJAN':
      case 'HYSTERIA':
      case 'HYSTERIA2':
      case 'HY2':
      case 'TUIC':
        return _xray;
      default:
        final engine = _nativeEngines[protocol.toUpperCase()];
        if (engine != null) return engine;
        throw UnsupportedError('Unsupported VPN protocol: $protocol');
    }
  }

  /// Prepares OS VPN authorization (Android VpnService.prepare / iOS NE manager).
  Future<bool> requestVpnPermission() => _platform.requestVpnPermission();
  String? get permissionProblem => _platform.permissionProblem;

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
