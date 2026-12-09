import 'package:flutter/services.dart';

/// Thin MethodChannel client for OS VPN permission / tunnel lifecycle + data dir.
///
/// Channel: `com.andgroupco.andvpn/vpn`
/// Android: VpnService.prepare + TUN (+ engine process when binary dropped)
/// iOS: returns not-wired until Packet Tunnel + entitlement land
class VpnPlatform {
  VpnPlatform({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('com.andgroupco.andvpn/vpn');

  final MethodChannel _channel;

  Future<bool> requestVpnPermission() async {
    try {
      final ok = await _channel.invokeMethod<bool>('requestVpnPermission');
      return ok ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<Map<String, dynamic>> startTunnel({
    required String protocol,
    required String config,
    required String endpoint,
    required int port,
  }) async {
    try {
      final raw = await _channel.invokeMethod<dynamic>('startTunnel', {
        'protocol': protocol,
        'config': config,
        'endpoint': endpoint,
        'port': port,
      });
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
      return {'state': 'disconnected', 'message': e.message ?? e.code};
    }
  }

  Future<Map<String, dynamic>> tunnelStatus() async {
    try {
      final raw = await _channel.invokeMethod<dynamic>('tunnelStatus');
      return _asStringMap(raw);
    } on MissingPluginException {
      return {'state': 'disconnected', 'message': 'plugin missing'};
    } on PlatformException catch (e) {
      return {'state': 'disconnected', 'message': e.message ?? e.code};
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

  static Map<String, dynamic> _asStringMap(dynamic raw) {
    if (raw is Map) {
      return raw.map((k, v) => MapEntry(k.toString(), v));
    }
    return <String, dynamic>{};
  }
}
