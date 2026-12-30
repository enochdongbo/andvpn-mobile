import 'package:andvpn_mobile/l10n/languages.dart';
import 'package:andvpn_mobile/l10n/strings/en.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every language must have every key, with the same {placeholders}.
void main() {
  Set<String> slots(String text) =>
      RegExp(r'\{[a-zA-Z]+\}').allMatches(text).map((m) => m[0]!).toSet();

  for (final language in appLanguages) {
    test('${language.code} matches English', () {
      expect(
        englishStrings.keys.toSet().difference(language.strings.keys.toSet()),
        isEmpty,
        reason: 'missing keys',
      );
      expect(
        language.strings.keys.toSet().difference(englishStrings.keys.toSet()),
        isEmpty,
        reason: 'keys English does not have',
      );
      for (final entry in englishStrings.entries) {
        final text = language.strings[entry.key]!;
        expect(text.trim(), isNotEmpty, reason: entry.key);
        expect(slots(text), slots(entry.value), reason: entry.key);
      }
    });
  }
}
