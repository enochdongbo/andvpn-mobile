/// How long a protocol may stay silent before Automatic tries the next one.
///
/// A blocked network does not refuse OpenVPN, it just never answers, and the
/// native engine alone would wait a full minute. OpenVPN tries its second port
/// after 8 seconds, so both get a turn.
const Duration kFallbackPatience = Duration(seconds: 20);

/// The longest any single attempt may take. The native OpenVPN engine allows a
/// minute, so this only catches an engine that never answers at all.
const Duration kConnectLimit = Duration(seconds: 75);

/// The order Automatic tries after the current choice: the types most likely to
/// pass a restricted network come first.
const _autoOrder = [
  'V2RAY',
  'AMNEZIAWG',
  'OPENVPN',
  'OPENCONNECT',
  'SOFTETHER',
  'WIREGUARD',
  'IPSEC',
];

/// Types that do not connect to AndVPN's own servers yet (owner's phone,
/// 25 December 2026). Take one out once it has really connected. A profile from
/// elsewhere, such as an imported WireGuard file, is not affected.
const notYetOnAndVpn = {'IPSEC', 'OPENCONNECT', 'SOFTETHER', 'WIREGUARD'};

/// True when the type is one AndVPN's servers cannot serve yet.
bool isNotYet(String id, {required bool fromAndVpn}) =>
    fromAndVpn && notYetOnAndVpn.contains(id.trim().toUpperCase());

const _engines = {
  'V2RAY',
  'AMNEZIAWG',
  'OPENVPN',
  'WIREGUARD',
  'IPSEC',
  'OPENCONNECT',
  'SOFTETHER',
};

/// Types this phone's system is too old for, asked once when the app starts.
Set<String> unsupportedByPhone = const {};

/// Whether the app can use the type on this phone.
bool hasEngine(String id) {
  final type = id.trim().toUpperCase();
  return _engines.contains(type) && !unsupportedByPhone.contains(type);
}

/// The next type in this profile to try, or null when all have had a turn.
String? nextAutoProtocol({
  required List<String> configuredProtocols,
  required Set<String> tried,
  bool fromAndVpn = false,
}) {
  final configured =
      configuredProtocols.map((id) => id.trim().toUpperCase()).toSet();
  final done = tried.map((id) => id.trim().toUpperCase()).toSet();
  for (final id in _autoOrder) {
    if (configured.contains(id) &&
        !done.contains(id) &&
        hasEngine(id) &&
        !isNotYet(id, fromAndVpn: fromAndVpn)) {
      return id;
    }
  }
  return null;
}

/// Whether a failure means "this network blocks it", so another protocol may
/// work. False when the person must act: permission, login or setup problems.
bool isBlockedFailure(String message) {
  final lowerMessage = message.toLowerCase();
  const excludedMessages = [
    'one-time permission',
    'network helper',
    'auth_failed',
    'authentication failed',
    'placeholder certificates',
    'import a ',
    'vpn permission denied',
    'permission denied',
    'entitlement',
    'plugin missing',
    'not wired yet',
    'packet tunnel',
  ];
  return !excludedMessages.any(lowerMessage.contains);
}

/// Whether to offer the "Switch to V2Ray" button after a failure.
bool shouldOfferV2RayFallback({
  required String protocol,
  required String message,
  required List<String> configuredProtocols,
}) {
  final active = protocol.trim().toUpperCase();
  if (active.isEmpty || active == 'V2RAY') return false;
  if (!configuredProtocols.any((id) => id.trim().toUpperCase() == 'V2RAY')) {
    return false;
  }
  return isBlockedFailure(message);
}

/// The name people know a connection type by.
String protocolName(String id) =>
    const {
      'V2RAY': 'V2Ray',
      'OPENVPN': 'OpenVPN',
      'WIREGUARD': 'WireGuard',
      'AMNEZIAWG': 'WireGuard Plus',
      'IPSEC': 'IKEv2',
      'OPENCONNECT': 'OpenConnect',
      'SOFTETHER': 'SoftEther',
      'SHADOWSOCKS': 'Shadowsocks',
      'TROJAN': 'Trojan',
      'HYSTERIA2': 'Hysteria2',
    }[id.trim().toUpperCase()] ??
    id;
