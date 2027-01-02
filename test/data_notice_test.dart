import 'dart:io';

import 'package:andvpn_mobile/app.dart';
import 'package:andvpn_mobile/l10n/app_localizations.dart';
import 'package:andvpn_mobile/services/data_notice.dart';
import 'package:andvpn_mobile/widgets/data_notice.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('stays accepted once accepted', () async {
    final dir = await Directory.systemTemp.createTemp('andvpn-notice');
    addTearDown(() => dir.delete(recursive: true));
    final store = DataNoticeStore(() async => dir.path);

    expect(await store.accepted(), isFalse);
    await store.accept();
    expect(await store.accepted(), isTrue);
  });

  testWidgets('closes only with "I understand"', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [AppLocalizations.delegate],
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDataNotice(context, onPrivacy: () {}),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Your data'), findsOneWidget);

    await tester.tap(find.text('I understand'));
    await tester.pumpAndSettle();
    expect(find.text('Your data'), findsNothing);
  });

  testWidgets('the app shows it at first launch when asked to', (tester) async {
    // No phone underneath: give incoming links a silent stream.
    tester.binding.defaultBinaryMessenger.setMockStreamHandler(
      const EventChannel('com.andgroupco.andvpn/import_events'),
      MockStreamHandler.inline(onListen: (arguments, events) {}),
    );
    await tester.pumpWidget(const AndVpnApp(askDataNotice: true));
    // The platform channel answers outside the test's fake clock.
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(() => Future<void>.delayed(
            const Duration(milliseconds: 20),
          ));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Your data'), findsOneWidget);
  });
}
