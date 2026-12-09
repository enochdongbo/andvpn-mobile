import 'dart:convert';

import 'package:andvpn_mobile/api/andvpn_api_client.dart';
import 'package:andvpn_mobile/models/andvpn_models.dart';
import 'package:andvpn_mobile/services/profile_import.dart';
import 'package:andvpn_mobile/services/profile_share.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ProfileImporter importer;

  setUp(() {
    importer = ProfileImporter(AndVpnApiClient());
  });

  test('imports andvpn:// round-trip from share encoder', () async {
    const cfg = AndVpnConfig(
      version: 1,
      deviceId: 'dev-qr',
      deviceName: 'QR Phone',
      ipAddress: '10.0.0.3',
      activeProtocol: 'V2RAY',
      protocols: [
        AndVpnProtocolEntry(
          protocol: 'V2RAY',
          displayName: 'V2Ray',
          config: '{}',
          transport: 'tcp',
          port: 443,
          endpoint: 'vs.andgroupco.com',
        ),
      ],
      connection: AndVpnConnectionMeta(
        sessionEndpoint: 'https://vpn.andgroupco.com/api/vpn/session',
        clientType: 'andvpn-mobile',
      ),
    );
    final uri = encodeAndVpnUri(cfg);
    final again = await importer.importText(uri);
    expect(again.deviceId, 'dev-qr');
    expect(again.deviceName, 'QR Phone');
  });

  test('imports raw JSON config', () async {
    final json = jsonEncode({
      'version': 1,
      'deviceId': 'dev-json',
      'deviceName': 'JSON',
      'ipAddress': '',
      'activeProtocol': 'V2RAY',
      'protocols': [],
      'connection': {
        'sessionEndpoint': 'https://vpn.andgroupco.com/api/vpn/session',
        'clientType': 'andvpn-mobile',
      },
    });
    final cfg = await importer.importText(json);
    expect(cfg.deviceId, 'dev-json');
  });

  test('imports share URI schemes', () async {
    final cfg = await importer.importText('vless://example.com:443?type=tcp');
    expect(cfg.activeProtocol, 'V2RAY');
    expect(cfg.preferredProtocol?.config.startsWith('vless://'), isTrue);
  });

  test('rejects empty', () async {
    expect(
      () => importer.importText('   '),
      throwsA(isA<AndVpnApiException>()),
    );
  });

  test('imports WireGuard conf', () async {
    const conf = '''
[Interface]
PrivateKey = abc
Address = 10.0.0.2/32

[Peer]
PublicKey = def
Endpoint = wg.example.com:51820
AllowedIPs = 0.0.0.0/0
''';
    final cfg = await importer.importText(conf, fileName: 'home.conf');
    expect(cfg.activeProtocol, 'WIREGUARD');
    expect(cfg.deviceName, 'home');
    expect(cfg.preferredProtocol?.endpoint, 'wg.example.com');
  });
}
