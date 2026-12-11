import 'vpn_engine.dart';
import 'vpn_platform.dart';

/// Sends one explicit protocol to the native VPN backend.
class NativeVpnEngine implements VpnEngine {
  NativeVpnEngine({
    required this.id,
    required this.protocol,
    VpnPlatform? platform,
  }) : _platform = platform ?? VpnPlatform();

  @override
  final VpnEngineId id;

  final String protocol;
  final VpnPlatform _platform;

  VpnStatus _status = VpnStatus.disconnected;

  @override
  Future<VpnStatus> connect({
    required String config,
    required String endpoint,
    required int port,
    Map<String, dynamic>? extras,
  }) async {
    _status = VpnStatus(
      state: VpnConnState.connecting,
      protocol: protocol,
      message: 'Starting native tunnel…',
    );
    final raw = await _platform.startTunnel(
      protocol: protocol,
      config: config,
      endpoint: endpoint,
      port: port,
      extras: extras,
    );
    _status = vpnStatusFromNative(raw, protocol: protocol);
    return _status;
  }

  @override
  Future<VpnStatus> disconnect() async {
    final raw = await _platform.stopTunnel();
    _status = vpnStatusFromNative(raw, protocol: protocol);
    return _status;
  }

  @override
  Future<VpnStatus> status() async {
    final raw = await _platform.tunnelStatus();
    if (_status.state == VpnConnState.connected ||
        _status.state == VpnConnState.connecting) {
      _status = vpnStatusFromNative(raw, protocol: protocol);
    }
    return _status;
  }
}
