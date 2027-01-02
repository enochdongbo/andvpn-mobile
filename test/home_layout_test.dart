import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:andvpn_mobile/api/andvpn_api_client.dart';
import 'package:andvpn_mobile/features/home/home_page.dart';
import 'package:andvpn_mobile/l10n/app_localizations.dart';
import 'package:andvpn_mobile/models/andvpn_models.dart';
import 'package:andvpn_mobile/services/network_settings.dart';
import 'package:andvpn_mobile/services/profile_disk.dart';
import 'package:andvpn_mobile/services/profile_store.dart';
import 'package:andvpn_mobile/services/usage_history.dart';
import 'package:andvpn_mobile/theme/andvpn_theme.dart';
import 'package:andvpn_mobile/vpn/vpn_engine.dart';
import 'package:andvpn_mobile/vpn/vpn_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

/// Lays the Connect screen out on real screen sizes. To also get pictures:
/// `ANDVPN_SHOTS=/some/folder flutter test test/home_layout_test.dart`
final String? _shots = Platform.environment['ANDVPN_SHOTS'];

const _sizes = {
  'small-phone': Size(320, 568),
  'phone': Size(390, 844),
  'phone-sideways': Size(844, 390),
  'tablet': Size(820, 1180),
  'tablet-wide': Size(1280, 800),
  'ipad': Size(1032, 1376),
  'ipad-wide': Size(1376, 1032),
};

class _Vpn extends VpnService {
  _Vpn(this.answer);
  final VpnStatus? answer;

  @override
  Future<bool> requestVpnPermission() async => true;
  @override
  Future<VpnStatus> connect({
    required String protocol,
    required String config,
    required String endpoint,
    required int port,
    Map<String, dynamic>? extras,
  }) =>
      answer == null ? Completer<VpnStatus>().future : Future.value(answer);
  @override
  Future<VpnStatus> disconnect({required String protocol}) async =>
      VpnStatus.disconnected;
  @override
  Future<Map<String, dynamic>> trafficStats() async => const {
        'rxBytes': 48234496,
        'txBytes': 5976883,
        'available': true,
      };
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

Future<void> _fonts() async {
  final root = File(Platform.resolvedExecutable).parent.parent.parent.parent;
  final candidates = [
    Directory('${root.path}/material_fonts'),
    Directory(
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts',
    ),
  ];
  final folder = candidates.firstWhere((d) => d.existsSync());
  Future<ByteData> font(String name) async =>
      ByteData.sublistView(await File('${folder.path}/$name').readAsBytes());
  for (final family in ['Segoe UI', 'Roboto']) {
    await (FontLoader(family)
          ..addFont(font('Roboto-Regular.ttf'))
          ..addFont(font('Roboto-Medium.ttf'))
          ..addFont(font('Roboto-Bold.ttf')))
        .load();
  }
  await (FontLoader('MaterialIcons')
        ..addFont(font('MaterialIcons-Regular.otf')))
      .load();
}

Future<void> _show(
  WidgetTester tester,
  Size size, {
  required bool dark,
  VpnStatus? answer,
  bool connect = true,
  bool profile = true,
  bool history = true,
  String locale = 'en',
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final store = ProfileStore(disk: _NoDisk());
  if (profile) {
    await store.upsert(
      const AndVpnConfig(
        version: 1,
        deviceId: 'd',
        deviceName: 'Alex’s phone',
        ipAddress: '10.0.0.1',
        activeProtocol: 'V2RAY',
        protocols: [
          AndVpnProtocolEntry(
            protocol: 'V2RAY',
            displayName: 'V2Ray',
            config: 'c',
            transport: 'tcp',
            port: 443,
            endpoint: 'vpn.example',
          ),
        ],
        connection: AndVpnConnectionMeta(
          sessionEndpoint: '/s',
          clientType: 'andvpn-mobile',
        ),
      ),
    );
  }
  var clock = DateTime(2026, 12, 24, 20);
  final usage = UsageHistory(overrideDir: '', now: () => clock);
  if (history) {
    for (var hour = 7; hour <= 20; hour++) {
      clock = DateTime(2026, 12, 24, hour);
      usage.begin();
      usage.record('d', received: hour * hour * 91234, sent: hour * 120000);
    }
  }
  final api = AndVpnApiClient();
  addTearDown(api.close);
  await tester.pumpWidget(
    RepaintBoundary(
      key: const ValueKey('shot'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: Locale(locale),
        theme: dark ? AndVpnTheme.dark() : AndVpnTheme.light(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: HomePage(
          vpn: _Vpn(answer),
          store: store,
          api: api,
          usage: usage,
          networkSettings: NetworkSettingsStore(),
          onAddProfile: (_) {},
          onScanQr: (_) {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (_shots != null) {
    await tester.runAsync(
      () => precacheImage(
        const AssetImage('assets/branding/andvpn.png'),
        tester.element(find.byType(HomePage)),
      ),
    );
  }
  await tester.pumpAndSettle();
  if (connect && profile) {
    await tester.ensureVisible(find.text('Connect'));
    await tester.tap(find.text('Connect'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // Let the short message at the bottom close by itself.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
  }
}

Future<void> _shoot(WidgetTester tester, String name) async {
  final folder = _shots;
  if (folder == null) return;
  final boundary = tester
      .renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1.5);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('$folder/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
  });
}

const _connected = VpnStatus(state: VpnConnState.connected);

Future<void> loadShotFonts() => _fonts();

void main() {
  setUpAll(_fonts);

  for (final MapEntry(key: name, value: size) in _sizes.entries) {
    testWidgets('$name: centred and nothing cut off', (tester) async {
      await _show(
        tester,
        size,
        dark: name != 'phone-sideways' && name != 'tablet' && name != 'ipad',
        answer: _connected,
      );
      expect(tester.takeException(), isNull);
      await _shoot(tester, name);

      final button = tester.getCenter(find.text('Disconnect'));
      final status = tester.getCenter(find.text('Connected with V2Ray'));
      expect(button.dx, closeTo(status.dx, 1), reason: 'one centre line');
      // Upright tablets keep one centred column, with a larger button.
      final uprightTablet = size.width >= 600 && size.height > size.width;
      if (size.width < 640 || uprightTablet) {
        expect(button.dx, closeTo(size.width / 2, 1), reason: 'on the screen');
      } else {
        final usage = tester.getRect(find.byKey(const ValueKey('usage-card')));
        expect(usage.left, greaterThan(size.width / 2 - 1));
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('connecting, ready, empty, large text and other languages',
      (tester) async {
    const phone = Size(390, 844);
    await _show(tester, phone, dark: false);
    expect(find.text('Cancel'), findsOneWidget);
    await _shoot(tester, 'state-connecting');
    await tester.pumpWidget(const SizedBox.shrink());

    await _show(tester, phone, dark: false, connect: false, history: false);
    expect(find.text('No data used in this period yet.'), findsOneWidget);
    await _shoot(tester, 'state-ready');
    await tester.pumpWidget(const SizedBox.shrink());

    await _show(tester, phone, dark: true, profile: false);
    await _shoot(tester, 'state-no-profile');
    await tester.pumpWidget(const SizedBox.shrink());

    for (final (locale, size) in [
      ('fr', _sizes['small-phone']!),
      ('zh', phone)
    ]) {
      await _show(tester, size, dark: true, connect: false, locale: locale);
      await _shoot(tester, 'language-$locale');
      await tester.pumpWidget(const SizedBox.shrink());
    }
    await _show(tester, phone, dark: true, connect: false, textScale: 1.6);
    await _shoot(tester, 'large-text');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the period menu changes the chart', (tester) async {
    await _show(tester, const Size(390, 844), dark: true, connect: false);
    await tester.ensureVisible(find.byKey(const ValueKey('usage-period')));
    await tester.tap(find.byKey(const ValueKey('usage-period')));
    await tester.pumpAndSettle();
    await _shoot(tester, 'period-menu');
    await tester.tap(find.text('Last 7 days').last);
    await tester.pumpAndSettle();
    expect(find.text('Thu'), findsOneWidget);
    await _shoot(tester, 'period-week');
  });
}
