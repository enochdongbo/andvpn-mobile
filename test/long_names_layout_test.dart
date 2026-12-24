import 'dart:io';
import 'dart:ui' as ui;

import 'package:andvpn_mobile/api/andvpn_api_client.dart';
import 'package:andvpn_mobile/features/configs/configs_page.dart';
import 'package:andvpn_mobile/features/home/home_page.dart';
import 'package:andvpn_mobile/l10n/app_localizations.dart';
import 'package:andvpn_mobile/models/andvpn_models.dart';
import 'package:andvpn_mobile/services/network_settings.dart';
import 'package:andvpn_mobile/services/profile_disk.dart';
import 'package:andvpn_mobile/services/profile_store.dart';
import 'package:andvpn_mobile/services/usage_history.dart';
import 'package:andvpn_mobile/theme/andvpn_theme.dart';
import 'package:andvpn_mobile/vpn/vpn_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'home_layout_test.dart' show loadShotFonts;

/// A very long profile name and server address on a small phone, light and
/// dark, on the Connect and Profiles screens.
void main() {
  setUpAll(loadShotFonts);
  final shots = Platform.environment['ANDVPN_SHOTS'];
  for (final dark in [false, true]) {
    for (final page in ['home', 'profiles']) {
      testWidgets('long names fit: $page ${dark ? 'dark' : 'light'}',
          (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final store = ProfileStore(disk: _NoDisk());
        for (var i = 0; i < 3; i++) {
          await store.upsert(AndVpnConfig(
            version: 1,
            deviceId: 'd$i',
            deviceName:
                'Enoch Kwateh Dongbo’s work phone in Monrovia number $i',
            ipAddress: '10.0.0.1',
            expiresAt: DateTime.now()
                .add(const Duration(days: 29))
                .toIso8601String(),
            activeProtocol: 'V2RAY',
            protocols: [
              AndVpnProtocolEntry(
                protocol: 'V2RAY',
                displayName: 'V2Ray',
                config: 'c$i',
                transport: 'tcp',
                port: 10086,
                endpoint: 'very-long-server-name.andgroupco.example:10086',
              ),
            ],
            connection: const AndVpnConnectionMeta(
              sessionEndpoint: '/s',
              clientType: 'andvpn-mobile',
            ),
          ));
        }
        final api = AndVpnApiClient();
        addTearDown(api.close);
        await tester.pumpWidget(RepaintBoundary(
          key: const ValueKey('shot'),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: dark ? AndVpnTheme.dark() : AndVpnTheme.light(),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: page == 'home'
                ? HomePage(
                    vpn: VpnService(),
                    store: store,
                    api: api,
                    usage: UsageHistory(overrideDir: ''),
                    networkSettings: NetworkSettingsStore(),
                    onAddProfile: (_) {},
                    onScanQr: (_) {},
                  )
                : ConfigsPage(store: store, api: api),
          ),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (page == 'home') {
          await tester.scrollUntilVisible(
              find.byKey(const ValueKey('subscription-card')), 100,
              scrollable: find.byType(Scrollable).first);
          await tester.pumpAndSettle();
        }
        if (shots != null) {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
              find.byKey(const ValueKey('shot')));
          await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 1.5);
            final png =
                await image.toByteData(format: ui.ImageByteFormat.png);
            await File('$shots/long-$page-${dark ? 'dark' : 'light'}.png')
                .writeAsBytes(png!.buffer.asUint8List());
          });
        }
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}

class _NoDisk extends ProfileDisk {
  @override
  Future<({List<AndVpnConfig> profiles, String? activeId})> load() async =>
      (profiles: <AndVpnConfig>[], activeId: null);
  @override
  Future<void> save({
    required List<AndVpnConfig> profiles,
    String? activeId,
  }) async {}
}
