import 'vpn_engine.dart';

/// OpenVPN engine stub — drop ABI binary later (no "install OpenVPN first").
///
/// Platform TODOs:
/// - Android: VpnService + ABI-specific openvpn under `jniLibs/<abi>/`
/// - iOS: Packet Tunnel / Network Extension (entitlement not claimed done)
/// See docs/ENGINE_DROP.md.
class OpenVpnEngine implements VpnEngine {
  @override
  VpnEngineId get id => VpnEngineId.openvpn;

  VpnStatus _status = VpnStatus.disconnected;

  @override
  Future<VpnStatus> connect({
    required String config,
    required String endpoint,
    required int port,
  }) async {
    // TODO(platform): MethodChannel → Android VpnService / iOS NEPacketTunnel
    _status = const VpnStatus(
      state: VpnConnState.failed,
      protocol: 'OPENVPN',
      message: 'OpenVPN tunnel not wired yet (platform channel stub)',
    );
    return _status;
  }

  @override
  Future<VpnStatus> disconnect() async {
    _status = VpnStatus.disconnected;
    return _status;
  }

  @override
  Future<VpnStatus> status() async => _status;
}
