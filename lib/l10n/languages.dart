import 'strings/ar.dart';
import 'strings/en.dart';
import 'strings/fr.dart';
import 'strings/zh.dart';

class AppLanguage {
  const AppLanguage(this.code, this.nativeName, this.dateTag, this.strings);

  final String code;

  /// The language's own name, as shown in the language list.
  final String nativeName;
  final String dateTag;
  final Map<String, String> strings;
}

/// Every language of the app. To add one: copy `strings/en.dart`, translate
/// it, and add a line here (and in `android/.../values-xx`, iOS
/// `xx.lproj`). English is first: it is used when the device has another.
/// Right-to-left layout follows from the language code.
const appLanguages = <AppLanguage>[
  AppLanguage('en', 'English', 'en-US', englishStrings),
  AppLanguage('fr', 'Français', 'fr-FR', frenchStrings),
  AppLanguage('zh', '中文', 'zh-CN', chineseStrings),
  AppLanguage('ar', 'العربية', 'ar', arabicStrings),
];

AppLanguage languageFor(String code) => appLanguages.firstWhere(
      (language) => language.code == code,
      orElse: () => appLanguages.first,
    );
