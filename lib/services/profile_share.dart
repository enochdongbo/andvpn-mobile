import 'dart:convert';

import '../models/andvpn_models.dart';

const uriScheme = 'andvpn';

/// Soft limit — denser QRs still render but are harder to scan (QR deferred).
const qrSoftMaxChars = 1800;

final _shareUriRe = RegExp(
  r'^(vmess|vless|ss|ssr|trojan|hysteria2?|hy2|tuic|wireguard|wg|socks|http|https|andvpn):\/\/',
  caseSensitive: false,
);

String _base64UrlEncode(String text) {
  final bytes = utf8.encode(text);
  return base64Url.encode(bytes).replaceAll('=', '');
}

String encodeAndVpnUri(AndVpnConfig config) {
  return '$uriScheme://${_base64UrlEncode(jsonEncode(config.toJson()))}';
}

String profileShareUri(AndVpnConfig config) {
  final blob = config.preferredProtocol?.config.trim() ?? '';
  if (blob.isNotEmpty && _shareUriRe.hasMatch(blob)) return blob;
  return encodeAndVpnUri(config);
}

String profileShareJson(AndVpnConfig config) =>
    const JsonEncoder.withIndent('  ').convert(config.toJson());

String profileShareFilename(AndVpnConfig config) {
  final raw = (config.deviceName.isNotEmpty ? config.deviceName : config.deviceId)
      .trim();
  final safe = raw
      .replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
  final clipped = safe.length > 64 ? safe.substring(0, 64) : safe;
  return '${clipped.isEmpty ? 'andvpn-profile' : clipped}.andvpn';
}

class ProfileSharePayload {
  const ProfileSharePayload({
    required this.uri,
    required this.json,
    required this.filename,
    required this.qrCrowded,
  });

  final String uri;
  final String json;
  final String filename;
  final bool qrCrowded;
}

ProfileSharePayload profileSharePayload(AndVpnConfig config) {
  final uri = profileShareUri(config);
  return ProfileSharePayload(
    uri: uri,
    json: profileShareJson(config),
    filename: profileShareFilename(config),
    qrCrowded: uri.length > qrSoftMaxChars,
  );
}
