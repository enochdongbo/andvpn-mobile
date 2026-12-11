import 'native_vpn_engine.dart';
import 'vpn_engine.dart';
import 'vpn_platform.dart';

/// OpenVPN engine facade — the bundled OpenVPN 2 backend on Android.
///
/// The iOS Packet Tunnel remains fail-closed until entitlement and an engine
/// are available.
class OpenVpnEngine extends NativeVpnEngine {
  OpenVpnEngine({VpnPlatform? platform})
      : super(
          id: VpnEngineId.openvpn,
          protocol: 'OPENVPN',
          platform: platform,
        );
}
