import 'vpn_engine.dart';

/// V2Ray/Xray engine stub — binaries land via [`docs/ENGINE_DROP.md`].
///
/// Platform TODOs:
/// - Android: run Xray in VpnService process; ABI-split under `jniLibs/<abi>/`
/// - iOS: Packet Tunnel provider + Network Extension entitlement (not claimed done)
class XrayEngine implements VpnEngine {
  @override
  VpnEngineId get id => VpnEngineId.xray;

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
      protocol: 'V2RAY',
      message: 'Xray tunnel not wired yet (platform channel stub)',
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
