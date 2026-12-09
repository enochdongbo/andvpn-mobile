import 'package:andvpn_mobile/services/update_checker.dart';
import 'package:andvpn_mobile/services/version_compare.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizeVersion strips leading v', () {
    expect(normalizeVersion('v0.1.2'), '0.1.2');
    expect(normalizeVersion('0.1.2'), '0.1.2');
  });

  test('isRemoteNewer matches desktop rules', () {
    expect(isRemoteNewer('0.2.0', '0.1.0'), isTrue);
    expect(isRemoteNewer('0.1.0', '0.1.0'), isFalse);
    expect(isRemoteNewer('0.1.0', '0.2.0'), isFalse);
    expect(shouldOfferUpdate('v0.1.1', ['0.1.0']), isTrue);
    expect(shouldOfferUpdate('v0.1.0', ['0.1.0']), isFalse);
  });

  test('marqueeVisible respects dismiss for version', () {
    final u = UpdateChecker(
      installedVersion: '0.1.0',
      startupDelay: Duration.zero,
    );
    u.adoptExternalHttpClient();
    expect(u.marqueeVisible, isFalse);
    u.phase = UpdatePhase.available;
    u.remoteVersion = '0.1.1';
    expect(u.marqueeVisible, isTrue);
    u.dismiss();
    expect(u.marqueeVisible, isFalse);
    u.dispose();
  });
}
