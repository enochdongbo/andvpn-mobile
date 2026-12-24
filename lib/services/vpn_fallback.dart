/// How long a protocol may stay silent before the app tries V2Ray instead.
///
/// A blocked network does not refuse OpenVPN, it just never answers, and the
/// native engine alone would wait a full minute. OpenVPN tries its second port
/// after 8 seconds, so both get a turn.
const Duration kFallbackPatience = Duration(seconds: 20);

/// The longest any single attempt may take. The native OpenVPN engine allows a
/// minute, so this only catches an engine that never answers at all.
const Duration kConnectLimit = Duration(seconds: 75);

/// Whether a failure means "this network blocks it", so another protocol may
/// work. False when the person must act: permission, login or setup problems.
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
