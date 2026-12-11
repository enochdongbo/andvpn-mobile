import 'package:andvpn_mobile/features/home/protocol_picker_sheet.dart';
import 'package:andvpn_mobile/l10n/app_localizations.dart';
import 'package:andvpn_mobile/models/andvpn_models.dart';
import 'package:andvpn_mobile/theme/andvpn_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('protocol picker stays within a phone viewport', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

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
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showProtocolPickerSheet(
                  context,
                  profile: _profile,
                ),
                child: const Text('Pick protocol'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pick protocol'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('SOFTETHER'));
    await tester.pumpAndSettle();
    expect(find.text('SOFTETHER'), findsOneWidget);
  });
}

const _profile = AndVpnConfig(
  version: 1,
  deviceId: 'device-1',
  deviceName: 'Test phone',
  ipAddress: '10.0.0.1',
  activeProtocol: 'OPENVPN',
  protocols: [
    AndVpnProtocolEntry(
      protocol: 'V2RAY',
      displayName: 'V2Ray',
      config: '{}',
      transport: 'tcp',
      port: 443,
      endpoint: 'vpn.example',
    ),
    AndVpnProtocolEntry(
      protocol: 'OPENVPN',
      displayName: 'OpenVPN',
      config: 'client',
      transport: 'udp',
      port: 1194,
      endpoint: 'vpn.example',
    ),
    AndVpnProtocolEntry(
      protocol: 'WIREGUARD',
      displayName: 'WireGuard',
      config: '[Interface]',
      transport: 'udp',
      port: 51820,
      endpoint: 'vpn.example',
    ),
    AndVpnProtocolEntry(
      protocol: 'IPSEC',
      displayName: 'IPsec',
      config: 'ipsec',
      transport: 'udp',
      port: 500,
      endpoint: 'vpn.example',
    ),
    AndVpnProtocolEntry(
      protocol: 'OPENCONNECT',
      displayName: 'OpenConnect',
      config: 'openconnect',
      transport: 'tcp',
      port: 443,
      endpoint: 'vpn.example',
    ),
    AndVpnProtocolEntry(
      protocol: 'SOFTETHER',
      displayName: 'SoftEther',
      config: 'softether',
      transport: 'tcp',
      port: 443,
      endpoint: 'vpn.example',
    ),
  ],
  connection: AndVpnConnectionMeta(
    sessionEndpoint: 'https://vpn.example/session',
    clientType: 'andvpn-mobile',
  ),
);
