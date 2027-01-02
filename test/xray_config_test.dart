import 'dart:convert';

import 'package:andvpn_mobile/vpn/xray_config.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _proxy(String config) =>
    (jsonDecode(config)['outbounds'] as List).first as Map<String, dynamic>;

void main() {
  test('VMess over WebSocket and TLS', () {
    final link = 'vmess://${base64.encode(utf8.encode(jsonEncode({
          'add': 'vpn.example',
          'port': '443',
          'id': 'test-id',
          'aid': '0',
          'net': 'ws',
          'host': 'cdn.example',
          'path': '/ws',
          'tls': 'tls',
        })))}';
    final proxy = _proxy(buildXrayConfig('# my profile\n$link\n'));
    final server = proxy['settings']['vnext'][0];
    expect(proxy['protocol'], 'vmess');
    expect(server['address'], 'vpn.example');
    expect(server['port'], 443);
    expect(server['users'][0]['id'], 'test-id');
    final stream = proxy['streamSettings'];
    expect(stream['network'], 'ws');
    expect(stream['wsSettings']['path'], '/ws');
    expect(stream['wsSettings']['headers']['Host'], 'cdn.example');
    expect(stream['tlsSettings']['serverName'], 'cdn.example');
    expect(stream['tlsSettings']['allowInsecure'], isFalse);
  });

  test('VLESS with Reality', () {
    final proxy = _proxy(
      buildXrayConfig(
        'vless://test-id@vpn.example:443?type=tcp&security=reality'
        '&pbk=key&sid=ab&sni=site.example&fp=chrome&flow=xtls-rprx-vision#Name',
      ),
    );
    expect(
        proxy['settings']['vnext'][0]['users'][0]['flow'], 'xtls-rprx-vision');
    expect(proxy['streamSettings']['realitySettings']['publicKey'], 'key');
    expect(proxy['streamSettings']['realitySettings']['serverName'],
        'site.example');
  });

  test('all traffic goes to the server and dead links are refused', () {
    final config = jsonDecode(buildXrayConfig('vless://i@h.example:443'));
    expect(config['inbounds'][0]['protocol'], 'tun');
    expect(config['routing']['rules'].last['outboundTag'], 'proxy');
    for (final bad in ['', 'vmess://???', 'vless://h.example:443', '{}']) {
      expect(() => buildXrayConfig(bad), throwsFormatException);
    }
  });

  test('site names get IPv4 answers only', () {
    final config = jsonDecode(buildXrayConfig('vless://i@h.example:443'));
    expect(config['dns']['queryStrategy'], 'UseIPv4');
    expect(config['outbounds'][1]['protocol'], 'dns');
    expect(config['routing']['rules'][0]['outboundTag'], 'dns-out');
  });

  test('a named server is reached by address and still called by name',
      () async {
    final built = buildXrayConfig(
      'vless://i@vpn.example:443?type=ws&security=tls',
    );
    final proxy = _proxy(
      await pinXrayAddress(built, lookup: (_) async => '203.0.113.7'),
    );
    expect(proxy['settings']['vnext'][0]['address'], '203.0.113.7');
    expect(proxy['streamSettings']['tlsSettings']['serverName'], 'vpn.example');
    expect(proxy['streamSettings']['wsSettings']['headers']['Host'],
        'vpn.example');
  });

  test('the name stays when it cannot be looked up', () async {
    final built = buildXrayConfig('vless://i@vpn.example:443');
    expect(await pinXrayAddress(built, lookup: (_) async => null), built);
  });
}
