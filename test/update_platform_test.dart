import 'package:andvpn_mobile/services/update_platform.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.andvpn/update');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return switch (call.method) {
        'getSupportedAbis' => ['arm64-v8a', 'armeabi-v7a'],
        'getUpdateCacheDirectory' =>
          '/data/user/0/com.andvpn/cache/andvpn-updates',
        'installApk' => {'state': 'permission_required'},
        _ => null,
      };
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('uses the Android update channel for device data and installer handoff',
      () async {
    final platform = MethodChannelUpdatePlatform(channel: channel);

    expect(await platform.getSupportedAbis(), ['arm64-v8a', 'armeabi-v7a']);
    expect(
      await platform.getUpdateCacheDirectory(),
      '/data/user/0/com.andvpn/cache/andvpn-updates',
    );
    expect(
      await platform.installApk('/cache/andvpn-updates/update.apk'),
      ApkInstallHandoff.permissionRequired,
    );
    expect(
      calls.map((call) => call.method),
      ['getSupportedAbis', 'getUpdateCacheDirectory', 'installApk'],
    );
    expect(calls.last.arguments, {'path': '/cache/andvpn-updates/update.apk'});
  });
}
