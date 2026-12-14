import 'package:andvpn_mobile/api/andvpn_api_client.dart';
import 'package:andvpn_mobile/app.dart';
import 'package:andvpn_mobile/features/configs/add_profile_sheet.dart';
import 'package:andvpn_mobile/features/configs/configs_page.dart';
import 'package:andvpn_mobile/features/home/home_page.dart';
import 'package:andvpn_mobile/l10n/app_localizations.dart';
import 'package:andvpn_mobile/models/andvpn_models.dart';
import 'package:andvpn_mobile/services/network_settings.dart';
import 'package:andvpn_mobile/services/profile_disk.dart';
import 'package:andvpn_mobile/services/profile_import.dart';
import 'package:andvpn_mobile/services/profile_store.dart';
import 'package:andvpn_mobile/theme/andvpn_theme.dart';
import 'package:andvpn_mobile/vpn/vpn_engine.dart';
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

  testWidgets('Connect uses the selected protocol and matching config',
      (tester) async {
    tester.view.physicalSize = const Size(1800, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = _RecordingApiClient();
    final vpn = _RecordingVpnService();
    final store = ProfileStore(disk: _MemoryProfileDisk());
    await store.upsert(
      _openVpnProfile(fetchToken: 'fetch-token'),
    );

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
        home: HomePage(
          vpn: vpn,
          store: store,
          api: api,
          networkSettings: NetworkSettingsStore(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Connect').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(api.protocol, 'OPENVPN');
    expect(vpn.protocol, 'OPENVPN');
    expect(vpn.config, 'openvpn-profile-content');

    await tester.pumpWidget(const SizedBox.shrink());
    api.close();
    store.dispose();
  });

  testWidgets('Connect succeeds when optional session API returns 502',
      (tester) async {
    tester.view.physicalSize = const Size(1800, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);

    final api = _RecordingApiClient()
      ..startSessionError = AndVpnApiException('Session API returned HTTP 502');
    final vpn = _RecordingVpnService();
    final store = ProfileStore(disk: _MemoryProfileDisk());
    await store.upsert(_openVpnProfile(fetchToken: 'fetch-token'));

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
        home: HomePage(
          vpn: vpn,
          store: store,
          api: api,
          networkSettings: NetworkSettingsStore(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Connect').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(api.startSessionCalls, 1);
    expect(vpn.protocol, 'OPENVPN');
    expect(vpn.config, 'openvpn-profile-content');
    expect(find.text('Disconnect'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    api.close();
    store.dispose();
  });

  testWidgets(
      'Connect lets a local OpenVPN import connect without an API session',
      (tester) async {
    tester.view.physicalSize = const Size(1800, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);

    final api = _RecordingApiClient();
    final vpn = _RecordingVpnService();
    final store = ProfileStore(disk: _MemoryProfileDisk());
    final imported = await ProfileImporter(api).importText(
      'client\nremote vpn.example.com 1194\nproto udp\n',
      fileName: 'home.ovpn',
    );
    await store.upsert(imported);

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
        home: HomePage(
          vpn: vpn,
          store: store,
          api: api,
          networkSettings: NetworkSettingsStore(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Connect').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(api.startSessionCalls, 0);
    expect(vpn.protocol, 'OPENVPN');
    expect(vpn.config, 'client\nremote vpn.example.com 1194\nproto udp');
    expect(find.text('Disconnect'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    api.close();
    store.dispose();
  });
}

AndVpnConfig _openVpnProfile({
  String deviceId = 'device-id',
  String activeProtocol = '',
  String? fetchToken,
}) {
  return AndVpnConfig(
    version: 1,
    deviceId: deviceId,
    deviceName: 'Test device',
    ipAddress: '10.0.0.1',
    activeProtocol: activeProtocol,
    protocols: const [
      AndVpnProtocolEntry(
        protocol: 'OPENVPN',
        displayName: 'OpenVPN',
        config: 'openvpn-profile-content',
        transport: 'udp',
        port: 1194,
        endpoint: 'vpn.example.com',
      ),
    ],
    connection: AndVpnConnectionMeta(
      sessionEndpoint: '/api/vpn/session',
      clientType: 'andvpn-mobile',
      fetchToken: fetchToken,
    ),
  );
}

class _RecordingApiClient extends AndVpnApiClient {
  String? protocol;
  var startSessionCalls = 0;
  Object? startSessionError;

  @override
  Future<SessionStartResult> startSession({
    required String deviceId,
    required String protocol,
    String? deviceToken,
    String? clientType,
  }) async {
    startSessionCalls++;
    this.protocol = protocol;
    final error = startSessionError;
    if (error != null) throw error;
    return const SessionStartResult(sessionToken: 'test-session');
  }

  @override
  Future<void> heartbeat(String sessionToken) async {}

  @override
  Future<void> endSession({
    required String sessionToken,
    required String deviceId,
  }) async {}
}

class _RecordingVpnService extends VpnService {
  String? protocol;
  String? config;

  @override
  Future<bool> requestVpnPermission() async => true;

  @override
  Future<VpnStatus> connect({
    required String protocol,
    required String config,
    required String endpoint,
    required int port,
    Map<String, dynamic>? extras,
  }) async {
    this.protocol = protocol;
    this.config = config;
    return const VpnStatus(state: VpnConnState.connected);
  }

  @override
  Future<VpnStatus> disconnect({required String protocol}) async =>
      VpnStatus.disconnected;

  @override
  Future<Map<String, dynamic>> trafficStats() async => const {
        'rxBytes': 0,
        'txBytes': 0,
      };
}

class _MemoryProfileDisk extends ProfileDisk {
  @override
  Future<({List<AndVpnConfig> profiles, String? activeId})> load() async =>
      (profiles: <AndVpnConfig>[], activeId: null);

  @override
  Future<void> save({
    required List<AndVpnConfig> profiles,
    String? activeId,
  }) async {}
}
