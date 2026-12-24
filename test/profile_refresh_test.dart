import 'package:andvpn_mobile/api/andvpn_api_client.dart';
import 'package:andvpn_mobile/models/andvpn_models.dart';
import 'package:andvpn_mobile/services/profile_refresh.dart';
import 'package:flutter_test/flutter_test.dart';

AndVpnProtocolEntry _entry(String config) => AndVpnProtocolEntry(
      protocol: 'OPENCONNECT',
      displayName: 'OpenConnect',
      config: config,
      transport: 'tcp',
      port: 8443,
      endpoint: 'vs.example.com',
    );

AndVpnConfig _saved({String? token = 't', String config = 'server = x'}) =>
    AndVpnConfig(
      version: 1,
      deviceId: 'd1',
      deviceName: 'My laptop',
      ipAddress: '',
      activeProtocol: 'OPENCONNECT',
      protocols: [_entry(config)],
      connection: AndVpnConnectionMeta(
        sessionEndpoint: '/s',
        clientType: 'andvpn-mobile',
        fetchUrl: 'https://vpn.example.com/fetch',
        fetchToken: token,
      ),
    );

class _Api extends AndVpnApiClient {
  _Api(this.answer);
  final AndVpnConfig? answer;

  @override
  Future<AndVpnConfig> hydrateManifest(AndVpnManifest manifest) async =>
      answer ?? (throw AndVpnApiException('offline'));
}

void main() {
  test('only an older sign-in profile is fetched again', () {
    expect(lacksSignIn('OPENCONNECT', _entry('server = x')), isTrue);
    expect(lacksSignIn('softether', null), isTrue);
    expect(lacksSignIn('OPENCONNECT', _entry('# $signInMark\nuser = a')),
        isFalse);
    expect(lacksSignIn('V2RAY', _entry('vless://x')), isFalse);
  });

  test('new settings keep the name and chosen type', () async {
    final answer = _saved(config: '# $signInMark').copyWith(
      deviceName: 'Name on the site',
      activeProtocol: 'WIREGUARD',
    );
    final fresh = await fetchAgain(_Api(answer), _saved());
    expect(fresh!.protocols.single.config, '# $signInMark');
    expect(fresh.deviceName, 'My laptop');
    expect(fresh.activeProtocol, 'OPENCONNECT');
  });

  test('the saved profile stays when the site cannot be asked', () async {
    expect(await fetchAgain(_Api(null), _saved()), isNull);
    expect(await fetchAgain(_Api(_saved()), _saved(token: null)), isNull);
  });
}
