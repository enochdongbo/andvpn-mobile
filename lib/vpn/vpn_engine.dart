/// Shared contract for on-device VPN protocol engines.
///
/// Engines are **bundled** per-ABI (Android) / architecture (iOS) — never download
/// at runtime into the UI process without a size/security review.
enum VpnEngineId {
  xray,
  openvpn,
  wireguard,
  ipsec,
  openconnect,
  softether,
}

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

/// Map native MethodChannel `{state, message, mode}` into [VpnStatus].
VpnStatus vpnStatusFromNative(
  Map<String, dynamic> raw, {
  required String protocol,
}) {
  final state = '${raw['state'] ?? ''}';
  final message = raw['message']?.toString();
  if (state == 'connected' && raw['mode'] == 'stub') {
    return VpnStatus(
      state: VpnConnState.failed,
      protocol: protocol,
      message:
          message ?? 'VPN engine is unavailable; traffic cannot be routed.',
    );
  }

  switch (state) {
    case 'connected':
      return VpnStatus(
        state: VpnConnState.connected,
        protocol: protocol,
        message: message,
      );
    case 'connecting':
      return VpnStatus(
        state: VpnConnState.connecting,
        protocol: protocol,
        message: message,
      );
    case 'disconnected':
      return VpnStatus(
        state: VpnConnState.disconnected,
        protocol: protocol,
        message: message,
      );
    default:
      return VpnStatus(
        state: VpnConnState.failed,
        protocol: protocol,
        message: message ?? 'Native tunnel failed ($state)',
      );
  }
}

abstract class VpnEngine {
  VpnEngineId get id;

  Future<VpnStatus> connect({
    required String config,
    required String endpoint,
    required int port,
    Map<String, dynamic>? extras,
  });

  Future<VpnStatus> disconnect();

  Future<VpnStatus> status();
}
