import 'package:andvpn_mobile/vpn/vpn_engine.dart';
import 'package:andvpn_mobile/vpn/vpn_platform.dart';
import 'package:andvpn_mobile/vpn/vpn_service.dart';
import 'package:andvpn_mobile/vpn/xray_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.andgroupco.andvpn/vpn');
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'requestVpnPermission':
          return true;
        case 'startTunnel':
          return {
            'state': 'connected',
            'message': 'TUN up (passthrough stub)',
            'mode': 'stub',
            'protocol': (call.arguments as Map?)?['protocol'] ?? 'V2RAY',
          };
        case 'stopTunnel':
          return {'state': 'disconnected'};
        case 'tunnelStatus':
          return {
            'state': 'connected',
            'message': 'TUN up (passthrough stub)',
            'mode': 'stub',
          };
        default:
          return null;
      }
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('VpnPlatform startTunnel maps connected', () async {
    final platform = VpnPlatform(channel: channel);
    final raw = await platform.startTunnel(
      protocol: 'V2RAY',
      config: 'cfg',
      endpoint: '1.2.3.4',
      port: 443,
    );
    expect(raw['state'], 'connected');
    expect(calls.map((c) => c.method), contains('startTunnel'));
  });

  test('VpnService rejects the native stub and disconnects via channel',
      () async {
    final vpn = VpnService(
      platform: VpnPlatform(channel: channel),
    );
    expect(await vpn.requestVpnPermission(), isTrue);

    final status = await vpn.connect(
      protocol: 'V2RAY',
      config: '{}',
      endpoint: 'example.test',
      port: 443,
    );
    expect(status.state, VpnConnState.failed);
    expect(status.message, contains('passthrough stub'));
    expect(status.protocol, 'V2RAY');

    final stopped = await vpn.disconnect(protocol: 'V2RAY');
    expect(stopped.state, VpnConnState.disconnected);
    expect(
        calls.map((c) => c.method), containsAll(['startTunnel', 'stopTunnel']));
  });

  test('VpnService preserves each configured protocol at the native boundary',
      () async {
    final vpn = VpnService(platform: VpnPlatform(channel: channel));

    for (final protocol in [
      'V2RAY',
      'OPENVPN',
      'WIREGUARD',
      'IPSEC',
      'OPENCONNECT',
      'SOFTETHER',
    ]) {
      calls.clear();
      final status = await vpn.connect(
        protocol: protocol,
        config: 'test-config',
        endpoint: 'vpn.example.test',
        port: 443,
      );

      expect(status.protocol, protocol);
      final startCall =
          calls.singleWhere((call) => call.method == 'startTunnel');
      expect(
        (startCall.arguments as Map<dynamic, dynamic>)['protocol'],
        protocol,
      );
    }
  });

  test('VpnService disconnect preserves native failures for each protocol',
      () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'stopTunnel') {
        return {'state': 'failed', 'message': 'vpn_manager_load_failed'};
      }
      return null;
    });

    final vpn = VpnService(platform: VpnPlatform(channel: channel));
    for (final protocol in ['V2RAY', 'OPENVPN']) {
      final status = await vpn.disconnect(protocol: protocol);

      expect(status.state, VpnConnState.failed);
      expect(status.protocol, protocol);
      expect(status.message, 'vpn_manager_load_failed');
    }
  });

  test('XrayEngine maps failed native state', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'startTunnel') {
        return {'state': 'failed', 'message': 'permission_required'};
      }
      return null;
    });
    final engine = XrayEngine(platform: VpnPlatform(channel: channel));
    final status = await engine.connect(
      config: '',
      endpoint: '',
      port: 0,
    );
    expect(status.state, VpnConnState.failed);
    expect(status.message, 'permission_required');
  });

  test('tunnel status and stop expose native manager errors', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      throw PlatformException(
        code: 'vpn_manager_load_failed',
        message: 'Network Extension is unavailable',
      );
    });

    final platform = VpnPlatform(channel: channel);
    final status = await platform.tunnelStatus();
    final stopped = await platform.stopTunnel();

    expect(status, containsPair('state', 'failed'));
    expect(status['message'], 'Network Extension is unavailable');
    expect(stopped, containsPair('state', 'failed'));
    expect(stopped['message'], 'Network Extension is unavailable');
  });

  test('vpnStatusFromNative covers states', () {
    expect(
      vpnStatusFromNative({'state': 'connected'}, protocol: 'OPENVPN').state,
      VpnConnState.connected,
    );
    expect(
      vpnStatusFromNative({'state': 'stub'}, protocol: 'V2RAY').state,
      VpnConnState.failed,
    );
  });

  test('native stub mode is never reported as connected', () {
    for (final protocol in ['V2RAY', 'OPENVPN']) {
      final status = vpnStatusFromNative(
        {
          'state': 'connected',
          'message': 'TUN up (passthrough stub)',
          'mode': 'stub',
        },
        protocol: protocol,
      );

      expect(status.state, VpnConnState.failed);
      expect(status.protocol, protocol);
      expect(status.message, contains('passthrough stub'));
    }
  });

  test('startTunnel success map may include mode engine', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'startTunnel') {
        return {
          'state': 'connected',
          'message': 'Engine up (libxray.so)',
          'mode': 'engine',
          'protocol': 'V2RAY',
        };
      }
      return null;
    });
    final platform = VpnPlatform(channel: channel);
    final raw = await platform.startTunnel(
      protocol: 'V2RAY',
      config: '{}',
      endpoint: '1.2.3.4',
      port: 443,
    );
    expect(raw['mode'], 'engine');
    expect(raw['state'], 'connected');
  });

  test('says why the VPN could not be set up', () async {
    const channel = MethodChannel('com.andgroupco.andvpn/why');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final platform = VpnPlatform(channel: channel);
    Future<String?> why(Object answer) async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (answer is PlatformException) throw answer;
        return answer;
      });
      await platform.requestVpnPermission();
      return platform.permissionProblem;
    }

    expect(await why(true), isNull);
    expect(await why(false), 'denied');
    expect(await why(PlatformException(code: 'vpn_simulator')), 'simulator');
    expect(await why(PlatformException(code: 'vpn_permission_denied')), 'denied');
    expect(await why(PlatformException(code: 'other')), 'failed');
    messenger.setMockMethodCallHandler(channel, null);
  });
}
