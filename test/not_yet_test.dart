import 'package:andvpn_mobile/services/vpn_fallback.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const all = ['V2RAY', 'WIREGUARD', 'IPSEC', 'OPENCONNECT', 'SOFTETHER'];

  test('Automatic skips what AndVPN cannot serve yet', () {
    expect(
      nextAutoProtocol(
        configuredProtocols: all,
        tried: {'V2RAY'},
        fromAndVpn: true,
      ),
      isNull,
    );
  });

  test('an imported file of the same type is still tried', () {
    expect(
      nextAutoProtocol(configuredProtocols: ['WIREGUARD'], tried: {}),
      'WIREGUARD',
    );
    expect(isNotYet('wireguard', fromAndVpn: false), isFalse);
    expect(isNotYet('wireguard', fromAndVpn: true), isTrue);
    expect(isNotYet('AMNEZIAWG', fromAndVpn: true), isFalse);
  });
}
