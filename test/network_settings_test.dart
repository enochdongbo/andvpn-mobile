import 'dart:io';

import 'package:andvpn_mobile/services/network_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('defaults round-trip through JSON', () {
    final original = NetworkSettings.defaults();
    final again = NetworkSettings.fromJson(original.toJson());
    expect(again.tunnel.enforceRoutes, isFalse);
    expect(again.dns.remoteDns, '1.1.1.1');
    expect(again.speedTest.endpointKey, 'cloudflare');
    expect(again.toTunnelExtras()['enforceRoutes'], isFalse);
  });

  test('store persists under override dir', () async {
    final dir = await Directory.systemTemp.createTemp('andvpn-net-');
    addTearDown(() => dir.delete(recursive: true));
    final store = NetworkSettingsStore(overrideDir: dir.path);
    await store.load();
    final next = store.current.copyWith(
      tunnel: store.current.tunnel.copyWith(enforceRoutes: true, killSwitch: true),
    );
    await store.save(next);
    final again = NetworkSettingsStore(overrideDir: dir.path);
    final loaded = await again.load();
    expect(loaded.tunnel.enforceRoutes, isTrue);
    expect(loaded.tunnel.killSwitch, isTrue);
  });
}
