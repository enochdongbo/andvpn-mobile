import 'native_vpn_engine.dart';
import 'vpn_engine.dart';
import 'vpn_platform.dart';

/// OpenVPN engine facade — native TUN via MethodChannel.
///
/// ## Real (Android)
/// - `startTunnel` / `stopTunnel`; native starts process when `libopenvpn.so` is dropped
///
/// ## Missing engine
/// - Connection fails before TUN setup; no packet-counting stub is reported as connected
/// - iOS Packet Tunnel remains fail-closed until entitlement + engine are available
/// See docs/ENGINE_DROP.md.
class OpenVpnEngine extends NativeVpnEngine {
  OpenVpnEngine({VpnPlatform? platform})
      : super(
          id: VpnEngineId.openvpn,
          protocol: 'OPENVPN',
          platform: platform,
        );
}
