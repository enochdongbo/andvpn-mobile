/// Wire-up to the **existing** AndVPN web API (same host as desktop).
///
/// This repo is a native shell only — no backend lives here.
/// Override at build time:
///   flutter run --dart-define=ANDVPN_API_BASE_URL=https://vpn.andgroupco.com
class ApiConfig {
  const ApiConfig._();

  static const String apiBaseUrl = String.fromEnvironment(
    'ANDVPN_API_BASE_URL',
    defaultValue: 'https://vpn.andgroupco.com',
  );

  static const String privacyUrl = String.fromEnvironment(
    'ANDVPN_PRIVACY_URL',
    defaultValue: 'https://vpn.andgroupco.com/privacy',
  );

  static const String clientType = String.fromEnvironment(
    'ANDVPN_CLIENT_TYPE',
    defaultValue: 'andvpn-mobile',
  );

  /// Session heartbeat / connect endpoint path (mirrors desktop `.andvpn` meta).
  static String get sessionEndpoint => '$apiBaseUrl/api/vpn/session';

  static Uri uri(String path) {
    final normalized = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$apiBaseUrl$normalized');
  }
}
