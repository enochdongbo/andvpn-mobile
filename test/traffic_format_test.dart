import 'package:andvpn_mobile/services/traffic_format.dart';
import 'package:andvpn_mobile/vpn/vpn_platform.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formatDataBytes covers units', () {
    expect(formatDataBytes(0), '0 B');
    expect(formatDataBytes(512), '512 B');
    expect(formatDataBytes(2048), '2.0 KB');
    expect(formatDataBytes(5 * 1024 * 1024), '5.0 MB');
  });

  test('formatRate covers units', () {
    expect(formatRate(100), '100 B/s');
    expect(formatRate(2048), '2.0 KB/s');
  });

  test('TrafficStats.fromNative respects available flag', () {
    final stub = TrafficStats.fromNative({
      'rxBytes': 0,
      'txBytes': 0,
      'available': false,
    });
    expect(stub.available, isFalse);

    final live = TrafficStats.fromNative({
      'rxBytes': 100,
      'txBytes': 50,
      'rxRateBps': 10,
      'txRateBps': 5,
      'available': true,
    });
    expect(live.available, isTrue);
    expect(live.rxBytes, 100);
    expect(live.txBytes, 50);
  });

  test(
      'TrafficStats parses optional daily and packet counters without fabricating them',
      () {
    final absent = TrafficStats.fromNative({
      'rxBytes': 100,
      'txBytes': 50,
      'available': true,
    });
    expect(absent.rxTodayBytes, isNull);
    expect(absent.txPackets, isNull);

    final reported = TrafficStats.fromNative({
      'rxBytes': 100,
      'txBytes': 50,
      'rxTodayBytes': 80,
      'txTodayBytes': 40,
      'rxPackets': 12,
      'txPackets': 9,
      'available': true,
    });
    expect(reported.rxTodayBytes, 80);
    expect(reported.txTodayBytes, 40);
    expect(reported.rxPackets, 12);
    expect(reported.txPackets, 9);
  });

  test('VpnPlatform getTrafficStats maps channel stub', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('com.andgroupco.andvpn/vpn');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getTrafficStats') {
        return {
          'rxBytes': 0,
          'txBytes': 0,
          'rxRateBps': 0,
          'txRateBps': 0,
          'available': false,
        };
      }
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    final raw = await VpnPlatform(channel: channel).getTrafficStats();
    expect(raw['available'], isFalse);
    expect(raw['rxBytes'], 0);
  });
}
