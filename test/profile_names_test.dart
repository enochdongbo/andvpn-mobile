import 'dart:io';

import 'package:andvpn_mobile/api/andvpn_api_client.dart';
import 'package:andvpn_mobile/services/endpoint_ping.dart';
import 'package:andvpn_mobile/services/profile_disk.dart';
import 'package:andvpn_mobile/services/profile_import.dart';
import 'package:andvpn_mobile/services/profile_names.dart';
import 'package:andvpn_mobile/services/profile_store.dart';
import 'package:flutter_test/flutter_test.dart';

const _ovpn = 'client\nproto udp\nremote vpn.example.com 1194\n<ca>\nx\n</ca>';
const _wg = '[Interface]\nPrivateKey = a\n[Peer]\nEndpoint = 1.2.3.4:51820';

void main() {
  late Directory dir;
  late ProfileStore store;
  final importer = ProfileImporter(AndVpnApiClient());

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('andvpn-names');
    store = ProfileStore(disk: ProfileDisk(overrideDir: dir.path));
  });
  tearDown(() => dir.delete(recursive: true));

  Future<void> add(String text) async =>
      store.upsert(await importer.importText(text));

  List<String> names() => [for (final p in store.profiles) p.deviceName];

  test('the same file again stays one profile and keeps its name', () async {
    await add(_ovpn);
    expect(names(), ['OpenVPN']);
    await store.rename(store.activeId!, 'Home');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await add(_ovpn);
    expect(names(), ['Home']);
  });

  test('two different ones of a type are told apart by a number', () async {
    await add(_wg);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await add(_wg.replaceFirst('PrivateKey = a', 'PrivateKey = b'));
    expect(names(), ['WireGuard', 'WireGuard 2']);
  });

  test('old "Imported" names and copies are cleaned up', () async {
    final first = await importer.importText(_ovpn);
    await File('${dir.path}/profiles.json').writeAsString('''
{"activeId":"b","profiles":[
 {"version":1,"deviceId":"a","deviceName":"Imported OpenVPN","activeProtocol":"OPENVPN",
  "protocols":[{"protocol":"OPENVPN","config":${_json(first.protocols.first.config)}}]},
 {"version":1,"deviceId":"b","deviceName":"Imported OpenVPN","activeProtocol":"OPENVPN",
  "protocols":[{"protocol":"OPENVPN","config":${_json(first.protocols.first.config)}}]}]}
''');
    await store.loadFromDisk();
    expect(names(), ['OpenVPN', 'OpenVPN 2']);
    expect(store.duplicates.map((p) => p.deviceId), ['a']);
    await store.removeDuplicates();
    expect(store.profiles.single.deviceId, 'b');
  });

  test('a port written into the address is not doubled', () {
    expect(probeTarget(endpoint: 'vs.example.com:10086', port: 10086),
        (host: 'vs.example.com', port: 10086));
    expect(splitHostPort('2001:db8::1'), (host: '2001:db8::1', port: null));
  });

  test('a server pool name becomes the type, with a side tag', () async {
    final made = await importer.importText(_wg);
    await store.upsert(made.copyWith(deviceName: 'pool_1787419511855_g'));
    expect(names(), ['WireGuard']);
    expect(typeTag(store.profiles.single), 'WG');
    expect(isOldAutoName('pool party laptop'), isFalse);
  });

  test('UDP types are not reported as unanswered', () async {
    await add(_wg);
    expect(await store.pingAll(), (answered: 0, asked: 0));
  });
}

String _json(String s) => '"${s.replaceAll('\n', r'\n')}"';
