import 'vpn_engine.dart';
import 'vpn_platform.dart';

/// OpenVPN engine facade — native TUN via MethodChannel; binary still stub.
///
/// ## Real
/// - Calls `startTunnel` / `stopTunnel` on Android (TUN establish path)
///
/// ## Stub
/// - No OpenVPN process; config handed to native only
/// - iOS returns `ne_not_wired` until Packet Tunnel + entitlement land
/// See docs/ENGINE_DROP.md.
class OpenVpnEngine implements VpnEngine {
  OpenVpnEngine({VpnPlatform? platform}) : _platform = platform ?? VpnPlatform();

  final VpnPlatform _platform;

  @override
  VpnEngineId get id => VpnEngineId.openvpn;

  VpnStatus _status = VpnStatus.disconnected;

  @override
  Future<VpnStatus> connect({
    required String config,
    required String endpoint,
    required int port,
  }) async {
    _status = const VpnStatus(
      state: VpnConnState.connecting,
      protocol: 'OPENVPN',
      message: 'Starting native tunnel…',
    );
    final raw = await _platform.startTunnel(
      protocol: 'OPENVPN',
      config: config,
      endpoint: endpoint,
      port: port,
    );
    _status = vpnStatusFromNative(raw, protocol: 'OPENVPN');
    return _status;
  }

  @override
  Future<VpnStatus> disconnect() async {
    await _platform.stopTunnel();
    _status = VpnStatus.disconnected;
    return _status;
  }

  @override
  Future<VpnStatus> status() async {
    final raw = await _platform.tunnelStatus();
    if (_status.state == VpnConnState.connected ||
        _status.state == VpnConnState.connecting) {
      _status = vpnStatusFromNative(raw, protocol: 'OPENVPN');
    }
    return _status;
  }
}
