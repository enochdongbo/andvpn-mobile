import 'dart:convert';

import 'package:andvpn_mobile/app.dart';
import 'package:andvpn_mobile/services/profile_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

String link() {
  final json = jsonEncode({
    'version': 1,
    'deviceId': 'asked-test',
    'deviceName': 'AskedTest',
    'ipAddress': '10.0.0.8',
    'activeProtocol': 'V2RAY',
    'protocols': [
      {
        'protocol': 'V2RAY',
        'displayName': 'V2Ray',
        'config': 'vless://8a1d5c2e-4b7f-4c19-9a3e-1f6b2d8c7e40@10.0.2.2:10086',
        'transport': 'tcp',
        'port': 10086,
        'endpoint': '10.0.2.2',
      },
    ],
  });
  return 'andvpn://${base64Url.encode(utf8.encode(json)).replaceAll('=', '')}';
}

void main() {
  testWidgets('a link handed to the running app asks, then saves on Add',
      (tester) async {
    const channel = MethodChannel('com.andgroupco.andvpn/import');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => {'kind': 'uri', 'text': link()},
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final store = ProfileStore();

    await tester.pumpWidget(AndVpnApp(store: store));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);
    expect(find.text('Add this profile?'), findsOneWidget);
    expect(store.profiles, isEmpty);

    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(store.profiles.map((p) => p.deviceId), ['asked-test']);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
