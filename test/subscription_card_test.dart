import 'package:andvpn_mobile/l10n/app_localizations.dart';
import 'package:andvpn_mobile/widgets/subscription_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('aligns the profile name to the card trailing edge',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: [AppLocalizations.delegate],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 350,
              child: SubscriptionCard(profileName: 'VPN Device'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final card =
        tester.getRect(find.byKey(const ValueKey('subscription-card')));
    final profile = tester.getRect(find.text('VPN Device'));
    expect(profile.right, closeTo(card.right - 13, 1));
  });
}
