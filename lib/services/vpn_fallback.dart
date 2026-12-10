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
