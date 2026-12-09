import 'package:flutter/services.dart';

import 'openvpn_engine.dart';
import 'vpn_engine.dart';
import 'xray_engine.dart';

/// Facade over engines + platform VPN permission / tunnel lifecycle.
///
/// Platform channel contract (TODO):
/// - Android: `com.andgroupco.andvpn/vpn` → VpnService prepare + start/stop
/// - iOS: same channel → NETunnelProviderManager + Packet Tunnel
///
/// Apple **Network Extension** entitlement is **required later** — not claimed done.
class VpnService {
  VpnService({
    MethodChannel? channel,
    XrayEngine? xray,
    OpenVpnEngine? openvpn,
  })  : _channel = channel ?? const MethodChannel('com.andgroupco.andvpn/vpn'),
        _xray = xray ?? XrayEngine(),
        _openvpn = openvpn ?? OpenVpnEngine();

  final MethodChannel _channel;
  final XrayEngine _xray;
  final OpenVpnEngine _openvpn;

  VpnEngine engineFor(String protocol) {
    switch (protocol.toUpperCase()) {
      case 'OPENVPN':
        return _openvpn;
      case 'V2RAY':
      case 'XRAY':
      default:
        return _xray;
    }
  }

  /// Requests OS VPN permission (Android VpnService.prepare / iOS NE prompt).
  Future<bool> requestVpnPermission() async {
    try {
      final ok = await _channel.invokeMethod<bool>('requestVpnPermission');
      return ok ?? false;
    } on MissingPluginException {
      // Scaffold: no native side yet.
      return false;
    }
  }

  Future<VpnStatus> connect({
    required String protocol,
    required String config,
    required String endpoint,
    required int port,
  }) {
    return engineFor(protocol).connect(
      config: config,
      endpoint: endpoint,
      port: port,
    );
  }

  Future<VpnStatus> disconnect({required String protocol}) {
    return engineFor(protocol).disconnect();
  }

  Future<VpnStatus> status({required String protocol}) {
    return engineFor(protocol).status();
  }
}
