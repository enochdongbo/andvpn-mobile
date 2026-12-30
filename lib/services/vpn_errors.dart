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
  // Engine messages are written in English: other languages get their own
  // sentence first, with the detail kept for whoever helps.
  if (t.locale.languageCode != 'en') return t.errorGeneric(message);
  return message;
}
