/// Shared contract for on-device VPN engines (Xray / OpenVPN / …).
///
/// Engines are **bundled** per-ABI (Android) / architecture (iOS) — never download
/// at runtime into the UI process without a size/security review.
enum VpnEngineId { xray, openvpn }

enum VpnConnState {
  disconnected,
  connecting,
  connected,
  disconnecting,
  failed,
}

class VpnStatus {
  const VpnStatus({
    required this.state,
    this.protocol,
    this.message,
    this.bytesRx,
    this.bytesTx,
  });

  final VpnConnState state;
  final String? protocol;
  final String? message;
  final int? bytesRx;
  final int? bytesTx;

  static const disconnected = VpnStatus(state: VpnConnState.disconnected);
}

abstract class VpnEngine {
  VpnEngineId get id;

  Future<VpnStatus> connect({
    required String config,
    required String endpoint,
    required int port,
  });

  Future<VpnStatus> disconnect();

  Future<VpnStatus> status();
}
