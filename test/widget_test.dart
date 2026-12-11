import 'package:andvpn_mobile/api/andvpn_api_client.dart';
import 'package:andvpn_mobile/app.dart';
import 'package:andvpn_mobile/features/configs/add_profile_sheet.dart';
import 'package:andvpn_mobile/features/configs/configs_page.dart';
import 'package:andvpn_mobile/features/home/home_page.dart';
import 'package:andvpn_mobile/l10n/app_localizations.dart';
import 'package:andvpn_mobile/services/network_settings.dart';
import 'package:andvpn_mobile/services/profile_store.dart';
import 'package:andvpn_mobile/theme/andvpn_theme.dart';
import 'package:andvpn_mobile/vpn/vpn_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AndVPN shell shows Home branding', (tester) async {
    await tester.pumpWidget(const AndVpnApp());
    // Avoid pumpAndSettle — NavigationBar / Material may schedule frames.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('AndVPN'), findsWidgets);
    expect(find.text('Connect'), findsWidgets);
  });

  testWidgets('Profiles add button renders its sheet on a phone viewport',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = AndVpnApiClient();
    final store = ProfileStore();
    await tester.pumpWidget(
      MaterialApp(
        theme: AndVpnTheme.dark(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: ConfigsPage(store: store, api: api),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(find.text('Import file / Open .andvpn'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    api.close();
    store.dispose();
  });

  testWidgets('Connect QR action uses a Navigator-aware context', (
    tester,
  ) async {
    final api = AndVpnApiClient();
    final store = ProfileStore();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: HomePage(
          vpn: VpnService(),
          store: store,
          api: api,
          networkSettings: NetworkSettingsStore(),
          onScanQr: (context) {
            Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => const Scaffold(
                  body: Text('Scanner test route'),
                ),
              ),
            );
          },
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(IconButton), findsWidgets);
    await tester.tap(find.byIcon(Icons.qr_code_scanner));
    await tester.pumpAndSettle();

    expect(find.text('Scanner test route'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    api.close();
    store.dispose();
  });

  testWidgets('Connect add-profile action opens its sheet', (tester) async {
    final api = AndVpnApiClient();
    final store = ProfileStore();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: HomePage(
          vpn: VpnService(),
          store: store,
          api: api,
          networkSettings: NetworkSettingsStore(),
          onAddProfile: (context) {
            showAddProfileSheet(
              context,
              store: store,
              api: api,
            );
          },
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.insert_drive_file_outlined), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    api.close();
    store.dispose();
  });
}
