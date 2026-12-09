import 'package:flutter/widgets.dart';

/// Minimal en / zh / fr scaffolding (no codegen yet — keeps deps lean).
class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static const supportedLocales = [
    Locale('en'),
    Locale('zh'),
    Locale('fr'),
  ];

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static final Map<String, Map<String, String>> _strings = {
    'en': {
      'appName': 'AndVPN',
      'navHome': 'Home',
      'navConfigs': 'Configs',
      'navSettings': 'Settings',
      'homeTitle': 'Connect',
      'homeHint': 'Import a profile, then connect. Tunnel engines run on-device.',
      'homeConnect': 'Connect',
      'homeDisconnect': 'Disconnect',
      'configsTitle': 'Profiles',
      'configsEmpty': 'No profiles yet. Import .andvpn, QR, or URI.',
      'configsPingAll': 'Ping all',
      'settingsTitle': 'Settings',
      'settingsApi': 'API host',
      'settingsLanguage': 'Language',
      'settingsAppearance': 'Appearance',
      'settingsTunnel': 'Tunnel',
      'settingsDns': 'DNS',
      'settingsRouting': 'Routing',
      'settingsSubscription': 'Subscription',
      'settingsAdvanced': 'Advanced',
      'settingsPrivacy': 'Privacy',
      'stubVpn': 'VPN engines are stubs — platform channels coming next.',
    },
    'zh': {
      'appName': 'AndVPN',
      'navHome': '首页',
      'navConfigs': '配置',
      'navSettings': '设置',
      'homeTitle': '连接',
      'homeHint': '导入配置后连接。隧道引擎在设备本地运行。',
      'homeConnect': '连接',
      'homeDisconnect': '断开',
      'configsTitle': '配置文件',
      'configsEmpty': '暂无配置。可导入 .andvpn、二维码或 URI。',
      'configsPingAll': '全部测速',
      'settingsTitle': '设置',
      'settingsApi': 'API 主机',
      'settingsLanguage': '语言',
      'settingsAppearance': '外观',
      'settingsTunnel': '隧道',
      'settingsDns': 'DNS',
      'settingsRouting': '路由',
      'settingsSubscription': '订阅',
      'settingsAdvanced': '高级',
      'settingsPrivacy': '隐私',
      'stubVpn': 'VPN 引擎为占位 — 平台通道即将接入。',
    },
    'fr': {
      'appName': 'AndVPN',
      'navHome': 'Accueil',
      'navConfigs': 'Configs',
      'navSettings': 'Réglages',
      'homeTitle': 'Connexion',
      'homeHint': 'Importez un profil, puis connectez. Les moteurs tournent sur l’appareil.',
      'homeConnect': 'Connecter',
      'homeDisconnect': 'Déconnecter',
      'configsTitle': 'Profils',
      'configsEmpty': 'Aucun profil. Importez .andvpn, QR ou URI.',
      'configsPingAll': 'Ping tout',
      'settingsTitle': 'Réglages',
      'settingsApi': 'Hôte API',
      'settingsLanguage': 'Langue',
      'settingsAppearance': 'Apparence',
      'settingsTunnel': 'Tunnel',
      'settingsDns': 'DNS',
      'settingsRouting': 'Routage',
      'settingsSubscription': 'Abonnement',
      'settingsAdvanced': 'Avancé',
      'settingsPrivacy': 'Confidentialité',
      'stubVpn': 'Moteurs VPN en stub — canaux natifs à venir.',
    },
  };

  String _t(String key) {
    final lang = locale.languageCode;
    return _strings[lang]?[key] ?? _strings['en']![key] ?? key;
  }

  String get appName => _t('appName');
  String get navHome => _t('navHome');
  String get navConfigs => _t('navConfigs');
  String get navSettings => _t('navSettings');
  String get homeTitle => _t('homeTitle');
  String get homeHint => _t('homeHint');
  String get homeConnect => _t('homeConnect');
  String get homeDisconnect => _t('homeDisconnect');
  String get configsTitle => _t('configsTitle');
  String get configsEmpty => _t('configsEmpty');
  String get configsPingAll => _t('configsPingAll');
  String get settingsTitle => _t('settingsTitle');
  String get settingsApi => _t('settingsApi');
  String get settingsLanguage => _t('settingsLanguage');
  String get settingsAppearance => _t('settingsAppearance');
  String get settingsTunnel => _t('settingsTunnel');
  String get settingsDns => _t('settingsDns');
  String get settingsRouting => _t('settingsRouting');
  String get settingsSubscription => _t('settingsSubscription');
  String get settingsAdvanced => _t('settingsAdvanced');
  String get settingsPrivacy => _t('settingsPrivacy');
  String get stubVpn => _t('stubVpn');
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      ['en', 'zh', 'fr'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale);

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) =>
      false;
}
