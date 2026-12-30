import 'package:flutter/services.dart';

/// Thin MethodChannel client for OS VPN permission / tunnel lifecycle + data dir.
///
/// Channel: `com.andgroupco.andvpn/vpn`
/// Android: VpnService.prepare + TUN (+ engine process when binary dropped)
/// iOS: Packet Tunnel manager is wired; entitlement + packet engine remain required
class VpnPlatform {
  VpnPlatform({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('com.andgroupco.andvpn/vpn');

  final MethodChannel _channel;

  /// Why the last [requestVpnPermission] said no: `simulator`, `denied` or
  /// `failed`. Null after a yes.
  String? permissionProblem;

  Future<bool> requestVpnPermission() async {
    permissionProblem = null;
    try {
      final ok = await _channel.invokeMethod<bool>('requestVpnPermission');
      // Android answers false when the person does not allow it.
      if (ok != true) permissionProblem = 'denied';
      return ok ?? false;
    } on MissingPluginException {
      permissionProblem = 'failed';
      return false;
    } on PlatformException catch (error) {
      permissionProblem = switch (error.code) {
        'vpn_simulator' => 'simulator',
        'vpn_permission_denied' => 'denied',
        _ => 'failed',
      };
      return false;
    }
  }

  Future<Map<String, dynamic>> startTunnel({
    required String protocol,
    required String config,
    required String endpoint,
    required int port,
    Map<String, dynamic>? extras,
  }) async {
    try {
      final args = <String, dynamic>{
        'protocol': protocol,
        'config': config,
        'endpoint': endpoint,
        'port': port,
        if (extras != null) ...extras,
      };
      final raw = await _channel.invokeMethod<dynamic>('startTunnel', args);
      return _asStringMap(raw);
    } on MissingPluginException {
      return {
        'state': 'failed',
        'message': 'VPN plugin missing (run on Android/iOS device/emulator)',
      };
    } on PlatformException catch (e) {
      return {
        'state': 'failed',
        'message': e.message ?? e.code,
        'code': e.code,
      };
    }
  }

  Future<Map<String, dynamic>> stopTunnel() async {
    try {
      final raw = await _channel.invokeMethod<dynamic>('stopTunnel');
      return _asStringMap(raw);
    } on MissingPluginException {
      return {'state': 'disconnected'};
    } on PlatformException catch (e) {
      return {
        'state': 'failed',
        'message': e.message ?? e.code,
        'code': e.code,
      };
    }
  }

  Future<Map<String, dynamic>> tunnelStatus() async {
    try {
      final raw = await _channel.invokeMethod<dynamic>('tunnelStatus');
      return _asStringMap(raw);
    } on MissingPluginException {
      return {'state': 'disconnected', 'message': 'plugin missing'};
    } on PlatformException catch (e) {
      return {
        'state': 'failed',
        'message': e.message ?? e.code,
        'code': e.code,
      };
    }
  }

  /// Connection types this phone's system cannot run.
  Future<Set<String>> unsupportedTypes() async {
    try {
      final raw = await _channel.invokeListMethod<String>('unsupportedTypes');
      return {...?raw};
    } on MissingPluginException {
      return const {};
    } on PlatformException {
      return const {};
    }
  }

  /// App-private files directory (Android filesDir / iOS Application Support).
  Future<String?> getDataDir() async {
    try {
      return await _channel.invokeMethod<String>('getDataDir');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Open https URL in the system browser (update / privacy) — no url_launcher dep.
  Future<bool> openExternal(String url) async {
    try {
      final ok =
          await _channel.invokeMethod<bool>('openExternal', {'url': url});
      return ok ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Native tunnel byte counters when the selected engine exposes them.
  Future<Map<String, dynamic>> getTrafficStats() async {
    try {
      final raw = await _channel.invokeMethod<dynamic>('getTrafficStats');
      return _asStringMap(raw);
    } on MissingPluginException {
      return {
        'rxBytes': 0,
        'txBytes': 0,
        'rxRateBps': 0,
        'txRateBps': 0,
        'available': false,
      };
    } on PlatformException {
      return {
        'rxBytes': 0,
        'txBytes': 0,
        'rxRateBps': 0,
        'txRateBps': 0,
        'available': false,
      };
    }
  }

  static Map<String, dynamic> _asStringMap(dynamic raw) {
    if (raw is Map) {
      return raw.map((k, v) => MapEntry(k.toString(), v));
    }
    return <String, dynamic>{};
  }
}
