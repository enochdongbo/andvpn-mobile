import 'package:andvpn_mobile/api/andvpn_api_client.dart';
import 'package:andvpn_mobile/models/andvpn_models.dart';
import 'package:andvpn_mobile/services/incoming_import.dart';
import 'package:andvpn_mobile/services/profile_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('consumePending imports JSON via method channel stub', () async {
    const method = MethodChannel('com.andgroupco.andvpn/import');
    const events = EventChannel('com.andgroupco.andvpn/import_events');
    final binder =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    binder.setMockMethodCallHandler(method, (call) async {
      if (call.method == 'consumeIncoming') {
        return {
          'kind': 'file',
          'text': '''
{"version":1,"deviceId":"from-file","deviceName":"File Profile",
 "ipAddress":"","activeProtocol":"V2RAY","protocols":[],
 "connection":{"sessionEndpoint":"https://vpn.andgroupco.com/api/vpn/session",
 "clientType":"andvpn-mobile"}}
''',
          'source': 'view',
        };
      }
      return null;
    });

    final store = ProfileStore();
    final svc = IncomingImportService(
      api: AndVpnApiClient(),
      store: store,
      channel: method,
      events: events,
    );
    AndVpnConfig? imported;
    svc.onImported = (c) => imported = c;
    svc.confirm = (_) async => true;
    await svc.consumePending();
    expect(imported?.deviceId, 'from-file');
    expect(store.profiles.any((p) => p.deviceId == 'from-file'), isTrue);

    binder.setMockMethodCallHandler(method, null);
  });

  test('nothing from outside is saved without a yes', () async {
    const method = MethodChannel('com.andgroupco.andvpn/import');
    const events = EventChannel('com.andgroupco.andvpn/import_events');
    final binder =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    binder.setMockMethodCallHandler(method, (call) async {
      if (call.method == 'consumeIncoming') {
        return {
          'kind': 'file',
          'text': '''
{"version":1,"deviceId":"from-file","deviceName":"File Profile",
 "ipAddress":"","activeProtocol":"V2RAY","protocols":[],
 "connection":{"sessionEndpoint":"https://vpn.andgroupco.com/api/vpn/session",
 "clientType":"andvpn-mobile"}}
''',
          'source': 'view',
        };
      }
      return null;
    });

    final store = ProfileStore();
    final svc = IncomingImportService(
      api: AndVpnApiClient(),
      store: store,
      channel: method,
      events: events,
    );
    AndVpnConfig? imported;
    svc.onImported = (c) => imported = c;
    svc.confirm = (_) async => false;
    await svc.consumePending();
    expect(imported, isNull);
    expect(store.profiles, isEmpty);

    binder.setMockMethodCallHandler(method, null);
  });
}
