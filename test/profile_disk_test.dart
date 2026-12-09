import 'dart:io';

import 'package:andvpn_mobile/models/andvpn_models.dart';
import 'package:andvpn_mobile/services/profile_disk.dart';
import 'package:andvpn_mobile/services/profile_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('andvpn_profiles_');
  });

  tearDown(() async {
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  test('ProfileDisk round-trips profiles + activeId', () async {
    final disk = ProfileDisk(overrideDir: tmp.path);
    const cfg = AndVpnConfig(
      version: 1,
      deviceId: 'dev-disk',
      deviceName: 'Disk Phone',
      ipAddress: '10.0.0.3',
      activeProtocol: 'V2RAY',
      protocols: [],
      connection: AndVpnConnectionMeta(
        sessionEndpoint: 'https://vpn.andgroupco.com/api/vpn/session',
        clientType: 'andvpn-mobile',
      ),
    );

    await disk.save(profiles: [cfg], activeId: 'dev-disk');
    final loaded = await disk.load();
    expect(loaded.profiles, hasLength(1));
    expect(loaded.profiles.first.deviceId, 'dev-disk');
    expect(loaded.activeId, 'dev-disk');
  });

  test('ProfileStore persists via disk', () async {
    final disk = ProfileDisk(overrideDir: tmp.path);
    final store = ProfileStore(disk: disk);
    await store.loadFromDisk();
    expect(store.profiles, isEmpty);

    await store.upsert(
      const AndVpnConfig(
        version: 1,
        deviceId: 'a',
        deviceName: 'A',
        ipAddress: '',
        activeProtocol: 'OPENVPN',
        protocols: [],
        connection: AndVpnConnectionMeta(
          sessionEndpoint: '',
          clientType: 'andvpn-mobile',
        ),
      ),
    );

    final store2 = ProfileStore(disk: disk);
    await store2.loadFromDisk();
    expect(store2.profiles, hasLength(1));
    expect(store2.activeId, 'a');
  });
}
