import 'dart:io';

import 'package:andvpn_mobile/services/network_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('defaults round-trip through JSON', () {
    final original = NetworkSettings.defaults();
    final again = NetworkSettings.fromJson(original.toJson());
    expect(again.tunnel.enforceRoutes, isTrue);
    expect(again.dns.remoteDns, '1.1.1.1');
    expect(again.speedTest.endpointKey, 'cloudflare');
    expect(again.toTunnelExtras()['enforceRoutes'], isTrue);
    expect(again.routing.rules, isEmpty);
  });

  test('default route can still be disabled explicitly', () {
    final settings = NetworkSettings.defaults().copyWith(
      tunnel: NetworkSettings.defaults().tunnel.copyWith(enforceRoutes: false),
    );

    final loaded = NetworkSettings.fromJson(settings.toJson());
    expect(loaded.tunnel.enforceRoutes, isFalse);
    expect(loaded.toTunnelExtras()['enforceRoutes'], isFalse);
  });

  test('migrates the old default route setting to full routing', () {
    final migrated = NetworkSettings.fromJson({
      'version': 1,
      'tunnel': {'enforceRoutes': false},
    });

    expect(migrated.tunnel.enforceRoutes, isTrue);
    expect(migrated.toJson()['version'], 2);
  });

  test('routing rules round-trip and appear in tunnel extras', () {
    final rule = RoutingRule.create(
      name: 'Block ads',
      action: 'block',
      domains: ['ads.example'],
    ).copyWith(
      geosite: ['category-ads-all'],
      geoip: ['private'],
      port: '443, 1000-2000',
      protocol: 'tls',
      network: 'tcp',
    );
    final original = NetworkSettings.defaults().copyWith(
      routing: RoutingPrefs(
        domainStrategy: 'IPIfNonMatch',
        manageRules: true,
        rules: [rule],
      ),
    );
    final again = NetworkSettings.fromJson(original.toJson());
    expect(again.routing.domainStrategy, 'IPIfNonMatch');
    expect(again.routing.manageRules, isTrue);
    expect(again.routing.rules, hasLength(1));
    expect(again.routing.rules.first.domains, ['ads.example']);
    expect(again.routing.rules.first.geosite, ['category-ads-all']);
    expect(again.routing.rules.first.geoip, ['private']);
    expect(again.routing.rules.first.port, '443, 1000-2000');
    expect(again.routing.rules.first.protocol, 'tls');
    expect(again.routing.rules.first.network, 'tcp');
    final extras = again.toTunnelExtras();
    expect(extras['manageRules'], isTrue);
    expect(extras['routingRules'], isA<List>());
    expect((extras['routingRules'] as List), hasLength(1));
  });

  test('DNS server list and geo preferences round-trip', () {
    final server = DnsServerEntry.create(
      label: 'Private resolver',
      address: 'https://dns.example/query',
      transport: 'doh',
    ).copyWith(enabled: false);
    final original = NetworkSettings.defaults().copyWith(
      dns: NetworkSettings.defaults().dns.copyWith(servers: [server]),
      geoAssets: GeoAssetsPrefs.defaults().copyWith(
        source: 'example/geo-assets',
        statusNote: 'Request recorded',
      ),
    );

    final again = NetworkSettings.fromJson(original.toJson());
    expect(again.dns.servers, hasLength(1));
    expect(again.dns.servers.single.toJson(), server.toJson());
    expect(again.geoAssets.source, 'example/geo-assets');
    expect(again.geoAssets.statusNote, 'Request recorded');
  });

  test('legacy DNS preferences without server list receive defaults', () {
    final settings = NetworkSettings.fromJson({
      'dns': {'remoteDns': '9.9.9.9'},
    });

    expect(settings.dns.remoteDns, '9.9.9.9');
    expect(settings.dns.servers, isNotEmpty);
  });

  test('store persists under override dir', () async {
    final dir = await Directory.systemTemp.createTemp('andvpn-net-');
    addTearDown(() => dir.delete(recursive: true));
    final store = NetworkSettingsStore(overrideDir: dir.path);
    await store.load();
    final next = store.current.copyWith(
      tunnel:
          store.current.tunnel.copyWith(enforceRoutes: true, killSwitch: true),
    );
    await store.save(next);
    final again = NetworkSettingsStore(overrideDir: dir.path);
    final loaded = await again.load();
    expect(loaded.tunnel.enforceRoutes, isTrue);
    expect(loaded.tunnel.killSwitch, isTrue);
  });
}
