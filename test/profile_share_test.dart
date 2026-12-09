import 'package:andvpn_mobile/models/andvpn_models.dart';
import 'package:andvpn_mobile/services/profile_share.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('profileSharePayload encodes uri and json', () {
    const cfg = AndVpnConfig(
      version: 1,
      deviceId: 'dev-1',
      deviceName: 'Test Phone',
      ipAddress: '10.0.0.2',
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

    final payload = profileSharePayload(cfg);
    expect(payload.filename, 'Test_Phone.andvpn');
    expect(payload.uri.startsWith('andvpn://'), isTrue);
    expect(payload.json.contains('dev-1'), isTrue);
  });
}
