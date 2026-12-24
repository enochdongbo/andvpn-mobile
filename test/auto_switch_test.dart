import 'dart:async';

import 'package:andvpn_mobile/api/andvpn_api_client.dart';
import 'package:andvpn_mobile/features/home/home_page.dart';
import 'package:andvpn_mobile/l10n/app_localizations.dart';
import 'package:andvpn_mobile/models/andvpn_models.dart';
import 'package:andvpn_mobile/services/network_settings.dart';
import 'package:andvpn_mobile/services/profile_disk.dart';
import 'package:andvpn_mobile/services/profile_store.dart';
import 'package:andvpn_mobile/theme/andvpn_theme.dart';
import 'package:andvpn_mobile/vpn/vpn_engine.dart';
import 'package:andvpn_mobile/vpn/vpn_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

/// A network where each protocol connects, fails with a message, or (null)
/// never answers, as a blocked one does.
class _Network extends VpnService {
  _Network(this.answers);
  final Map<String, VpnStatus?> answers;
  final log = <String>[];

  @override
  Future<bool> requestVpnPermission() async => true;

  @override
  Future<VpnStatus> connect({
    required String protocol,
    required String config,
    required String endpoint,
    required int port,
    Map<String, dynamic>? extras,
  }) {
    log.add('try $protocol');
    final answer = answers[protocol];
    return answer == null ? Completer<VpnStatus>().future : Future.value(answer);
  }

  @override
  Future<VpnStatus> disconnect({required String protocol}) async {
    log.add('stop $protocol');
    return VpnStatus.disconnected;
  }

  @override
  Future<Map<String, dynamic>> trafficStats() async =>
      const {'rxBytes': 0, 'txBytes': 0};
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

const _connected = VpnStatus(state: VpnConnState.connected);
VpnStatus _failed(String why) =>
    VpnStatus(state: VpnConnState.failed, message: why);

Future<ProfileStore> _tapConnect(
  WidgetTester tester,
  _Network network, {
  List<String> protocols = const ['OPENVPN', 'V2RAY'],
}) async {
  tester.view.physicalSize = const Size(1800, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  final store = ProfileStore(disk: _NoDisk());
  await store.upsert(
    AndVpnConfig(
      version: 1,
      deviceId: 'd',
      deviceName: 'Phone',
      ipAddress: '10.0.0.1',
      activeProtocol: 'OPENVPN',
      protocols: [
        for (final p in protocols)
          AndVpnProtocolEntry(
            protocol: p,
            displayName: p,
            config: 'c',
            transport: 'udp',
            port: 1194,
            endpoint: 'vpn.example.com',
          ),
      ],
      connection: const AndVpnConnectionMeta(
        sessionEndpoint: '/api/vpn/session',
        clientType: 'andvpn-mobile',
      ),
    ),
  );
  final api = AndVpnApiClient();
  addTearDown(api.close);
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
        vpn: network,
        store: store,
        api: api,
        networkSettings: NetworkSettingsStore(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Connect').first);
  await tester.pump();
  return store;
}

Future<void> _close(WidgetTester tester) =>
    tester.pumpWidget(const SizedBox.shrink());

void main() {
  testWidgets('a silent network: V2Ray takes over after 20 seconds',
      (tester) async {
    final network = _Network({'OPENVPN': null, 'V2RAY': _connected});
    final store = await _tapConnect(tester, network);

    await tester.pump(const Duration(seconds: 19));
    expect(network.log, ['try OPENVPN'], reason: 'gives OpenVPN its turn');

    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 100));
    expect(network.log, ['try OPENVPN', 'stop OPENVPN', 'try V2RAY']);
    expect(find.text('Disconnect'), findsOneWidget);
    expect(store.active!.activeProtocol, 'V2RAY', reason: 'first next time');
    await _close(tester);
  });

  testWidgets('a quick network failure switches at once', (tester) async {
    final network =
        _Network({'OPENVPN': _failed('unreachable'), 'V2RAY': _connected});
    await _tapConnect(tester, network);
    await tester.pump(const Duration(milliseconds: 100));
    expect(network.log, ['try OPENVPN', 'stop OPENVPN', 'try V2RAY']);
    await _close(tester);
  });

  testWidgets('a refused login never switches', (tester) async {
    final network =
        _Network({'OPENVPN': _failed('AUTH_FAILED'), 'V2RAY': _connected});
    final store = await _tapConnect(tester, network);
    await tester.pump(const Duration(seconds: 30));
    expect(network.log, ['try OPENVPN', 'stop OPENVPN']);
    expect(store.active!.activeProtocol, 'OPENVPN');
    await _close(tester);
  });

  testWidgets('both blocked: one try each, and the choice is put back',
      (tester) async {
    final network = _Network({
      'OPENVPN': _failed('unreachable'),
      'V2RAY': _failed('unreachable'),
    });
    final store = await _tapConnect(tester, network);
    await tester.pump(const Duration(seconds: 1));
    expect(network.log,
        ['try OPENVPN', 'stop OPENVPN', 'try V2RAY', 'stop V2RAY']);
    expect(store.active!.activeProtocol, 'OPENVPN');
    expect(find.text('Connect'), findsWidgets, reason: 'can try again');
    await _close(tester);
  });

  testWidgets('without V2Ray, OpenVPN keeps its full time', (tester) async {
    final network = _Network({'OPENVPN': null});
    await _tapConnect(tester, network, protocols: const ['OPENVPN']);
    await tester.pump(const Duration(seconds: 45));
    expect(network.log, ['try OPENVPN']);
    await _close(tester);
  });

  testWidgets('an engine that never answers does not spin for ever', (
    tester,
  ) async {
    final network = _Network({'OPENVPN': null});
    await _tapConnect(tester, network, protocols: const ['OPENVPN']);
    await tester.pump(const Duration(seconds: 76));
    await tester.pump();
    expect(network.log, ['try OPENVPN', 'stop OPENVPN']);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await _close(tester);
  });

  testWidgets('Cancel stops a connection that is being made', (tester) async {
    final network = _Network({'OPENVPN': null});
    await _tapConnect(tester, network, protocols: const ['OPENVPN']);
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    await tester.pump();
    expect(network.log, ['try OPENVPN', 'stop OPENVPN']);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await _close(tester);
  });

  testWidgets('Automatic tries each type in turn until one answers', (
    tester,
  ) async {
    final network = _Network({
      'OPENVPN': _failed('unreachable'),
      'V2RAY': _failed('unreachable'),
      'WIREGUARD': _connected,
    });
    final store = await _tapConnect(
      tester,
      network,
      protocols: const ['OPENVPN', 'WIREGUARD', 'V2RAY'],
    );
    await tester.pump(const Duration(seconds: 1));
    expect(network.log, [
      'try OPENVPN',
      'stop OPENVPN',
      'try V2RAY',
      'stop V2RAY',
      'try WIREGUARD',
    ]);
    expect(store.active!.activeProtocol, 'WIREGUARD');
    expect(find.text('Connected with WireGuard'), findsOneWidget);
    await _close(tester);
  });
}
