import 'dart:io' show Platform;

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

/// Whether this build has an engine for the type.
bool hasEngine(String id, {bool? isIos}) {
  const android = {
    'V2RAY',
    'AMNEZIAWG',
    'OPENVPN',
    'WIREGUARD',
    'IPSEC',
    'OPENCONNECT',
    'SOFTETHER',
  };
  const ios = {'V2RAY', 'WIREGUARD', 'AMNEZIAWG', 'IPSEC'};
  final engines = (isIos ?? Platform.isIOS) ? ios : android;
  return engines.contains(id.trim().toUpperCase());
}

/// The next type in this profile to try, or null when all have had a turn.
String? nextAutoProtocol({
  required List<String> configuredProtocols,
  required Set<String> tried,
}) {
  final configured =
      configuredProtocols.map((id) => id.trim().toUpperCase()).toSet();
  final done = tried.map((id) => id.trim().toUpperCase()).toSet();
  for (final id in _autoOrder) {
    if (configured.contains(id) && !done.contains(id) && hasEngine(id)) {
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
    }[id.trim().toUpperCase()] ??
    id;
