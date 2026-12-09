import 'package:andvpn_mobile/services/expiry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('blank expiry is lifetime', () {
    final info = describeExpiry(null);
    expect(info.kind, ExpiryKind.none);
  });

  test('far-future sentinel is lifetime', () {
    final info = describeExpiry('2099-01-01T00:00:00Z');
    expect(info.kind, ExpiryKind.none);
  });

  test('past date is expired', () {
    final info = describeExpiry(
      '2020-01-01T00:00:00Z',
      DateTime.utc(2024, 1, 1),
    );
    expect(info.kind, ExpiryKind.expired);
    expect(info.tone, ExpiryTone.bad);
  });
}
