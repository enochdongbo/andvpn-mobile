import '../api/andvpn_api_client.dart';
import '../models/andvpn_models.dart';

/// The types that sign in with a name and password.
const _signInTypes = {'IPSEC', 'OPENCONNECT', 'SOFTETHER'};

/// The site writes this into every profile that carries sign-in details.
const signInMark = 'andvpn-login:v1';

/// True for a profile saved before the site put sign-in details in it.
bool lacksSignIn(String protocol, AndVpnProtocolEntry? entry) =>
    _signInTypes.contains(protocol.toUpperCase()) &&
    !(entry?.config.contains(signInMark) ?? false);

/// The profile with its connection settings fetched again, keeping its name and
/// chosen type. Null when the site cannot be asked, so the saved one is used.
Future<AndVpnConfig?> fetchAgain(
  AndVpnApiClient api,
  AndVpnConfig saved,
) async {
  final url = saved.connection.fetchUrl?.trim() ?? '';
  final token = saved.connection.fetchToken?.trim() ?? '';
  if (url.isEmpty || token.isEmpty) return null;
  try {
    final fresh = await api
        .hydrateManifest(
          AndVpnManifest(
            version: 2,
            format: 'andvpn-manifest',
            deviceId: saved.deviceId,
            deviceName: saved.deviceName,
            ipAddress: saved.ipAddress,
            activeProtocol: saved.activeProtocol,
            fetchUrl: url,
            fetchToken: token,
            sessionEndpoint: saved.connection.sessionEndpoint,
            clientType: saved.connection.clientType,
          ),
        )
        .timeout(const Duration(seconds: 20));
    if (fresh.deviceId != saved.deviceId || fresh.protocols.isEmpty) {
      return null;
    }
    return saved.copyWith(protocols: fresh.protocols);
  } catch (_) {
    return null;
  }
}
