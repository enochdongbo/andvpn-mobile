import 'native_vpn_engine.dart';
import 'vpn_engine.dart';
import 'vpn_platform.dart';

/// V2Ray/Xray engine facade — native TUN via MethodChannel.
///
/// ## Android
/// - VMess/VLESS run in an isolated `VpnService` backed by the pinned Xray AAR
/// - Other Xray-compatible share links are rejected until their profiles are supported
///
/// ## Other platforms
/// - iOS Packet Tunnel remains fail-closed until entitlement + engine are available
/// See docs/ENGINE_DROP.md.
class XrayEngine extends NativeVpnEngine {
  XrayEngine({VpnPlatform? platform})
      : super(
          id: VpnEngineId.xray,
          protocol: 'V2RAY',
          platform: platform,
        );
}
