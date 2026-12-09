import '../config/api_config.dart';

/// Thin HTTP client for the existing AndVPN web API.
///
/// Auth, subscription refresh, and session endpoints live on the web backend.
/// Tunneling stays on-device (VpnService / NetworkExtension + bundled engines).
///
/// TODO: wire real HTTP (dart:io / package:http) once auth + fetch-token flows
/// match desktop `AndVpnConfig` / `AndVpnManifest`.
class AndVpnApiClient {
  AndVpnApiClient({String? baseUrl}) : baseUrl = baseUrl ?? ApiConfig.apiBaseUrl;

  final String baseUrl;

  String get sessionEndpoint => '$baseUrl/api/vpn/session';

  /// Placeholder — replace with authenticated profile / subscription fetch.
  Future<Map<String, dynamic>?> fetchSessionStub() async {
    // ignore: avoid_print
    // Intentional scaffold: no network until auth is ported.
    return null;
  }

  Uri resolve(String path) => ApiConfig.uri(path);
}
