import 'dart:convert';

import '../api/andvpn_api_client.dart';
import '../config/api_config.dart';
import '../models/andvpn_models.dart';
import 'vpn_fallback.dart';
import 'profile_share.dart';

/// Import pasted QR payloads, share URIs, .andvpn JSON, or WG/OpenVPN conf.
///
/// Mirrors desktop `configParse` / Add Profile sheet entry points.
class ProfileImporter {
  ProfileImporter(this.api);

  final AndVpnApiClient api;

  static final _shareUriRe = RegExp(
    r'^(vmess|vless|ss|ssr|trojan|hysteria2?|hy2|tuic|wireguard|wg|socks|http|https|andvpn):\/\/',
    caseSensitive: false,
  );

  Future<AndVpnConfig> importText(String raw, {String? fileName}) async {
    final text = raw.trim();
    if (text.isEmpty) {
      throw AndVpnApiException('Empty import payload');
    }

    // Conf formats before JSON — WireGuard starts with `[Interface]`.
    if (_isWireGuardConf(text)) {
      return _wrapConf(
        protocol: 'WIREGUARD',
        displayName: 'WireGuard',
        conf: text,
        fileName: fileName,
        transport: 'udp',
      );
    }

    if (_isOpenVpnConf(text)) {
      return _wrapConf(
        protocol: 'OPENVPN',
        displayName: 'OpenVPN',
        conf: text,
        fileName: fileName,
        transport: 'tcp',
      );
    }

    if (text.startsWith('{') || text.startsWith('[')) {
      return api.importRawJson(text);
    }

    if (text.toLowerCase().startsWith('$uriScheme://')) {
      return _fromAndVpnUri(text);
    }

    if (_shareUriRe.hasMatch(text)) {
      return _fromShareUri(text);
    }

    // QR scanners sometimes wrap URIs with whitespace / newlines mid-string.
    final collapsed = text.replaceAll(RegExp(r'\s+'), '');
    if (collapsed != text) {
      return importText(collapsed, fileName: fileName);
    }

    throw AndVpnApiException(
      'Unrecognized import — .andvpn JSON, andvpn://, share URI, WireGuard .conf, or OpenVPN .ovpn',
    );
  }

  static bool _isWireGuardConf(String text) {
    final upper = text.toUpperCase();
    return upper.contains('[INTERFACE]') && upper.contains('[PEER]');
  }

  static bool _isOpenVpnConf(String text) {
    final lower = text.toLowerCase();
    return lower.contains('client') &&
        (lower.contains('remote ') || lower.contains('<ca>'));
  }

  AndVpnConfig _wrapConf({
    required String protocol,
    required String displayName,
    required String conf,
    required String transport,
    String? fileName,
  }) {
    final stamp = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    var label = (fileName ?? '').trim();
    if (label.isNotEmpty) {
      label = label.replaceAll(
          RegExp(r'\.(conf|ovpn|andvpn|json)$', caseSensitive: false), '');
    }
    if (label.isEmpty) label = displayName;

    String endpoint = '';
    var port = 0;
    if (protocol == 'WIREGUARD') {
      final m =
          RegExp(r'Endpoint\s*=\s*([^:\s\]]+):(\d+)', caseSensitive: false)
              .firstMatch(conf);
      endpoint = m?.group(1) ?? '';
      port = int.tryParse(m?.group(2) ?? '') ?? 0;
    } else {
      final m = RegExp(r'remote\s+(\S+)\s+(\d+)', caseSensitive: false)
          .firstMatch(conf);
      endpoint = m?.group(1) ?? '';
      port = int.tryParse(m?.group(2) ?? '') ?? 0;
    }

    return AndVpnConfig(
      version: 1,
      deviceId: 'local-${protocol.toLowerCase()}-$stamp',
      deviceName: label,
      ipAddress: '',
      activeProtocol: protocol,
      protocols: [
        AndVpnProtocolEntry(
          protocol: protocol,
          displayName: displayName,
          config: conf.trim(),
          transport: transport,
          port: port,
          endpoint: endpoint,
          supportsQr: false,
        ),
      ],
      connection: AndVpnConnectionMeta(
        sessionEndpoint: '${ApiConfig.apiBaseUrl}/api/vpn/session',
        clientType: ApiConfig.clientType,
      ),
    );
  }

  AndVpnConfig _fromAndVpnUri(String uri) {
    final prefix = '$uriScheme://';
    final encoded = uri.substring(prefix.length);
    final padded = encoded.padRight(
      encoded.length + ((4 - encoded.length % 4) % 4),
      '=',
    );
    try {
      final jsonText = utf8.decode(base64Url.decode(padded));
      final decoded = jsonDecode(jsonText);
      if (decoded is! Map) {
        throw AndVpnApiException('andvpn:// payload was not a JSON object');
      }
      return AndVpnConfig.fromJson(Map<String, dynamic>.from(decoded));
    } on AndVpnApiException {
      rethrow;
    } catch (e) {
      throw AndVpnApiException('Invalid andvpn:// URI: $e');
    }
  }

  /// The name after "#" in a share link, when its maker gave one.
  static String? _linkName(String uri) {
    final at = uri.indexOf('#');
    if (at < 0) return null;
    try {
      final name = Uri.decodeComponent(uri.substring(at + 1)).trim();
      return name.isEmpty ? null : name;
    } catch (_) {
      return null;
    }
  }

  AndVpnConfig _fromShareUri(String uri) {
    final scheme = uri.split(':').first.toLowerCase();
    final protocol = switch (scheme) {
      'vmess' || 'vless' => 'V2RAY',
      'ss' || 'ssr' => 'SHADOWSOCKS',
      'trojan' => 'TROJAN',
      'hysteria' || 'hysteria2' || 'hy2' => 'HYSTERIA2',
      'tuic' => 'TUIC',
      'wireguard' || 'wg' => 'WIREGUARD',
      'socks' || 'http' || 'https' => scheme.toUpperCase(),
      _ => 'V2RAY',
    };
    final stamp = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    final host = Uri.tryParse(uri)?.host ?? '';
    return AndVpnConfig(
      version: 1,
      deviceId: 'import-$stamp',
      deviceName: _linkName(uri) ?? protocolName(protocol),
      ipAddress: host,
      activeProtocol: protocol,
      protocols: [
        AndVpnProtocolEntry(
          protocol: protocol,
          displayName: protocol,
          config: uri,
          transport: '',
          port: Uri.tryParse(uri)?.port ?? 0,
          endpoint: host,
          supportsQr: true,
        ),
      ],
      connection: AndVpnConnectionMeta(
        sessionEndpoint: '${ApiConfig.apiBaseUrl}/api/vpn/session',
        clientType: ApiConfig.clientType,
      ),
    );
  }
}
