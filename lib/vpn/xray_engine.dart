import 'dart:io' show Platform;

import 'native_vpn_engine.dart';
import 'vpn_engine.dart';
import 'vpn_platform.dart';
import 'xray_config.dart';

/// V2Ray through Xray. Android reads the share link itself; the iOS tunnel is
/// given a ready Xray configuration.
class XrayEngine extends NativeVpnEngine {
  XrayEngine({VpnPlatform? platform, bool? isIos})
      : _isIos = isIos ?? Platform.isIOS,
        super(
          id: VpnEngineId.xray,
          protocol: 'V2RAY',
          platform: platform,
        );

  final bool _isIos;

  @override
  Future<VpnStatus> connect({
    required String config,
    required String endpoint,
    required int port,
    Map<String, dynamic>? extras,
  }) async {
    if (!_isIos) {
      return super.connect(
        config: config,
        endpoint: endpoint,
        port: port,
        extras: extras,
      );
    }
    try {
      final json = await pinXrayAddress(buildXrayConfig(
        config,
        dnsServer: '${extras?['dnsServer'] ?? '1.1.1.1'}',
      ));
      final server = xrayServer(json);
      return await super.connect(
        config: '',
        endpoint: server.host,
        port: server.port,
        extras: {...?extras, 'xrayConfig': json},
      );
    } on FormatException catch (error) {
      return VpnStatus(
        state: VpnConnState.failed,
        protocol: protocol,
        message: error.message,
      );
    }
  }
}
