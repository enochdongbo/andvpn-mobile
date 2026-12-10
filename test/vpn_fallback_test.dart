import 'package:andvpn_mobile/services/vpn_fallback.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fallback is offered only after an eligible non-V2Ray tunnel failure',
      () {
    expect(
      shouldOfferV2RayFallback(
        protocol: 'OPENVPN',
        message: 'Could not reach the VPN server (network or protocol blocked).',
        configuredProtocols: ['OPENVPN', 'V2RAY'],
      ),
      isTrue,
    );
    expect(
      shouldOfferV2RayFallback(
        protocol: 'V2RAY',
        message: 'Connection failed',
        configuredProtocols: ['OPENVPN', 'V2RAY'],
      ),
      isFalse,
    );
    expect(
      shouldOfferV2RayFallback(
        protocol: 'OPENVPN',
        message: 'Connection failed',
        configuredProtocols: ['OPENVPN'],
      ),
      isFalse,
    );
  });

  test('fallback is hidden for setup, permission, and authentication failures',
      () {
    for (final message in [
      'VPN permission denied',
      'Authentication failed — re-import the device profile.',
      'AndVPN needs one-time permission to install its network helper.',
    ]) {
      expect(
        shouldOfferV2RayFallback(
          protocol: 'OPENVPN',
          message: message,
          configuredProtocols: ['OPENVPN', 'V2RAY'],
        ),
        isFalse,
      );
    }
  });
}
