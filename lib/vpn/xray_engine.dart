import 'vpn_engine.dart';
import 'vpn_platform.dart';

/// V2Ray/Xray engine facade — native TUN via MethodChannel.
///
/// ## Real (Android)
/// - `startTunnel` / `stopTunnel`; native starts process when `libxray.so` is dropped
///
/// ## Missing engine
/// - Connection fails before TUN setup; no packet-counting stub is reported as connected
/// - iOS Packet Tunnel remains fail-closed until entitlement + engine are available
/// See docs/ENGINE_DROP.md.
class XrayEngine implements VpnEngine {
  XrayEngine({VpnPlatform? platform}) : _platform = platform ?? VpnPlatform();

  final VpnPlatform _platform;

  @override
  VpnEngineId get id => VpnEngineId.xray;

  VpnStatus _status = VpnStatus.disconnected;

  @override
  Future<VpnStatus> connect({
    required String config,
    required String endpoint,
    required int port,
    Map<String, dynamic>? extras,
  }) async {
    _status = const VpnStatus(
      state: VpnConnState.connecting,
      protocol: 'V2RAY',
      message: 'Starting native tunnel…',
    );
    final raw = await _platform.startTunnel(
      protocol: 'V2RAY',
      config: config,
      endpoint: endpoint,
      port: port,
      extras: extras,
    );
    _status = vpnStatusFromNative(raw, protocol: 'V2RAY');
    return _status;
  }

  @override
  Future<VpnStatus> disconnect() async {
    final raw = await _platform.stopTunnel();
    _status = vpnStatusFromNative(raw, protocol: 'V2RAY');
    return _status;
  }

  @override
  Future<VpnStatus> status() async {
    final raw = await _platform.tunnelStatus();
    if (_status.state == VpnConnState.connected ||
        _status.state == VpnConnState.connecting) {
      _status = vpnStatusFromNative(raw, protocol: 'V2RAY');
    }
    return _status;
  }
}
