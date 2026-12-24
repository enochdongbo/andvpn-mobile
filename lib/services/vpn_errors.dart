import '../l10n/app_localizations.dart';

/// Turns a native engine message into something a person can act on.
/// Messages it does not recognise are shown as they are.
String friendlyConnectError(String message, AppLocalizations t) {
  final lower = message.toLowerCase();
  if (lower.contains('handshake timed out')) return t.errorNoHandshake;
  if (lower.contains('before the timeout') ||
      lower.contains('timed out waiting')) {
    return t.errorTimedOut;
  }
  if (lower.contains('not implemented on android') ||
      lower.contains('engine is not installed')) {
    return t.errorNotSupported;
  }
  return message;
}
