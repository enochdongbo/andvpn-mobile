import 'dart:convert';
import 'dart:io';

import '../config/api_config.dart';
import '../models/andvpn_models.dart';

/// Thin HTTP client for the existing AndVPN web API (same host as desktop).
///
/// Uses `dart:io` only — no `http` package (keeps the binary lean).
/// Session start / heartbeat / end mirror desktop `SessionClient`.
/// Manifest hydrate mirrors desktop `resolve_manifest` candidate order.
class AndVpnApiClient {
  AndVpnApiClient({
    String? baseUrl,
    String? userAgent,
    HttpClient? httpClient,
  })  : baseUrl = baseUrl ?? ApiConfig.apiBaseUrl,
        userAgent = userAgent ?? ApiConfig.userAgent,
        _http = httpClient ?? HttpClient();

  final String baseUrl;
  final String userAgent;
  final HttpClient _http;

  /// Mobile-first protocol preference when hydrating a v2 manifest.
  static const List<String> mobileFetchProtocols = [
    'V2RAY',
    'OPENVPN',
    'WIREGUARD',
    'IPSEC',
    'SOFTETHER',
    'OPENCONNECT',
  ];

  String get sessionEndpoint => '$baseUrl/api/vpn/session';

  Uri resolve(String path) => ApiConfig.uri(path);

  void close() => _http.close(force: true);

  /// POST `/api/vpn/session/start` — returns sessionToken or sessionId.
  Future<SessionStartResult> startSession({
    required String deviceId,
    required String protocol,
    String? deviceToken,
    String? clientType,
  }) async {
    final body = await _postJson(
      '/api/vpn/session/start',
      {
        'deviceId': deviceId,
        'protocol': protocol,
        'clientType': clientType ?? ApiConfig.clientType,
      },
      bearer: deviceToken,
    );
    final token = (body['sessionToken'] as String?) ??
        (body['sessionId'] as String?);
    if (token == null || token.isEmpty) {
      throw AndVpnApiException('Session response missing sessionToken/sessionId');
    }
    return SessionStartResult(sessionToken: token);
  }

  /// POST `/api/vpn/session/heartbeat`
  Future<void> heartbeat(String sessionToken) async {
    await _postJson('/api/vpn/session/heartbeat', {
      'sessionToken': sessionToken,
    });
  }

  /// POST `/api/vpn/session/end`
  Future<void> endSession({
    required String sessionToken,
    required String deviceId,
  }) async {
    await _postJson('/api/vpn/session/end', {
      'sessionToken': sessionToken,
      'deviceId': deviceId,
    });
  }

  /// Hydrate a v2 manifest via fetchUrl + fetchToken (desktop-compatible order).
  Future<AndVpnConfig> hydrateManifest(AndVpnManifest manifest) async {
    final token = manifest.fetchToken.trim();
    final fetchUrl = manifest.fetchUrl.trim();
    if (token.isEmpty || fetchUrl.isEmpty) {
      throw AndVpnApiException('Manifest missing fetchUrl/fetchToken');
    }

    final protocols = mobileFetchProtocols.join(',');
    final candidates = <Uri>[
      _appendQuery(fetchUrl, {
        'token': token,
        'protocols': protocols,
        'clientType': 'mobile',
      }),
      _appendQuery(fetchUrl, {'token': token, 'protocols': protocols}),
      _appendQuery(fetchUrl, {'token': token, 'clientType': 'mobile'}),
      _appendQuery(fetchUrl, {'token': token}),
    ];

    AndVpnApiException? last;
    for (final url in candidates) {
      try {
        final body = await _getJson(url);
        final cfg = AndVpnConfig.fromJson(body);
        if (cfg.version != 1) {
          throw AndVpnApiException('Unexpected config version ${cfg.version}');
        }
        return cfg.copyWith(
          connection: cfg.connection.copyWith(
            fetchUrl: manifest.fetchUrl,
            fetchToken: cfg.connection.fetchToken ?? manifest.fetchToken,
          ),
        );
      } on AndVpnApiException catch (e) {
        last = e;
      }
    }
    throw last ?? AndVpnApiException('Failed to fetch config from server');
  }

  /// Parse pasted JSON as v1 config or v2 manifest (hydrate when v2).
  Future<AndVpnConfig> importRaw(String raw) => importRawJson(raw);

  Future<AndVpnConfig> importRawJson(String raw) async {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw AndVpnApiException('Expected a JSON object');
    }
    final map = Map<String, dynamic>.from(decoded);
    final version = (map['version'] as num?)?.toInt();
    final format = map['format'] as String?;
    final isManifest = version == 2 || format == 'andvpn-manifest';
    if (isManifest) {
      return hydrateManifest(AndVpnManifest.fromJson(map));
    }
    return AndVpnConfig.fromJson(map);
  }

  Future<Map<String, dynamic>> _postJson(
    String path,
    Map<String, dynamic> payload, {
    String? bearer,
  }) async {
    final uri = resolve(path);
    final req = await _http.postUrl(uri);
    _applyHeaders(req, bearer: bearer);
    req.add(utf8.encode(jsonEncode(payload)));
    final res = await req.close().timeout(const Duration(seconds: 15));
    final text = await res.transform(utf8.decoder).join();
    final status = res.statusCode;
    if (status < 200 || status >= 300) {
      throw AndVpnApiException('Session API returned HTTP $status');
    }
    if (text.isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(text);
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    return <String, dynamic>{};
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final req = await _http.getUrl(uri);
    req.headers.set(HttpHeaders.userAgentHeader, userAgent);
    req.headers.set(HttpHeaders.acceptHeader, 'application/json');
    req.followRedirects = false;
    final res = await req.close().timeout(const Duration(seconds: 45));
    final text = await res.transform(utf8.decoder).join();
    final status = res.statusCode;
    if (status == 301 || status == 302 || status == 307 || status == 308) {
      throw AndVpnApiException(
        'Server returned $status redirect. Ensure the app can reach the VPN API.',
      );
    }
    if (status < 200 || status >= 300) {
      throw AndVpnApiException(_httpErrorDetail(status, text));
    }
    final decoded = jsonDecode(text);
    if (decoded is! Map) {
      throw AndVpnApiException('Resolved config was not a JSON object');
    }
    return Map<String, dynamic>.from(decoded);
  }

  void _applyHeaders(HttpClientRequest req, {String? bearer}) {
    req.headers.set(HttpHeaders.userAgentHeader, userAgent);
    req.headers.set(HttpHeaders.acceptHeader, 'application/json');
    req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
    if (bearer != null && bearer.isNotEmpty) {
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $bearer');
    }
  }

  static Uri _appendQuery(String base, Map<String, String> pairs) {
    final uri = Uri.parse(base);
    final q = Map<String, String>.from(uri.queryParameters)..addAll(pairs);
    return uri.replace(queryParameters: q);
  }

  static String _httpErrorDetail(int status, String body) {
    switch (status) {
      case 401:
        return 'Config link expired. Re-download from the dashboard.';
      case 403:
        return 'Access denied for this config token. Re-download the .andvpn file.';
      case 404:
        return 'Device not found.';
      default:
        try {
          final v = jsonDecode(body);
          if (v is Map && v['error'] is String) {
            return 'Server returned $status: ${v['error']}';
          }
        } catch (_) {/* ignore */}
        return 'Server returned $status';
    }
  }
}

class AndVpnApiException implements Exception {
  AndVpnApiException(this.message);
  final String message;

  @override
  String toString() => message;
}
