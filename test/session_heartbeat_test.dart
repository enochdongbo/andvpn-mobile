import 'package:andvpn_mobile/api/andvpn_api_client.dart';
import 'package:andvpn_mobile/services/session_heartbeat.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('SessionHeartbeat start/stop toggles isRunning', () {
    final api = AndVpnApiClient();
    final hb = SessionHeartbeat(api);
    expect(hb.isRunning, isFalse);
    hb.start('tok', intervalSecs: 15);
    expect(hb.isRunning, isTrue);
    hb.stop();
    expect(hb.isRunning, isFalse);
    api.close();
  });

  test('empty token does not start', () {
    final api = AndVpnApiClient();
    final hb = SessionHeartbeat(api);
    hb.start('  ');
    expect(hb.isRunning, isFalse);
    api.close();
  });
}
