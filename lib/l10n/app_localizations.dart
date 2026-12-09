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
      'homeNoProfile': 'No profile selected — import one in Configs.',
      'homeSessionOk': 'Connected: API session + Android TUN (engine if dropped; else stub).',
      'homeSessionFail': 'Connect failed',
      'homeVpnPermissionDenied': 'VPN permission denied — allow the system VPN dialog.',
      'homeHeartbeatOn': 'Heartbeat active while connected',
      'homeTraffic': 'Data usage',
      'homeTrafficStub': 'Counters appear when the tunnel reports traffic.',
      'homeDownload': 'Download',
      'homeUpload': 'Upload',
      'configsTitle': 'Profiles',
      'configsEmpty': 'No profiles yet. Import .andvpn JSON (v1 or v2 manifest).',
      'configsPingAll': 'Ping all',
      'configsPingStub': 'Ping is a placeholder until the platform probe lands.',
      'configsPingDone': 'TCP ping finished',
      'configsSort': 'Sort',
      'configsSortName': 'Name',
      'configsSortNameAsc': 'Name A–Z',
      'configsSortNameDesc': 'Name Z–A',
      'configsSortProtocol': 'Protocol',
      'configsSortRecent': 'Recent',
      'configsImport': 'Import',
      'configsImportHint': 'Paste .andvpn JSON (v1 config or v2 manifest)',
      'configsImportAction': 'Import',
      'configsImportOk': 'Profile imported',
      'configsImportFail': 'Import failed',
      'configsImportFailed': 'Import failed',
      'configsRemove': 'Remove',
      'actionCancel': 'Cancel',
      'actionImport': 'Import',
      'cancel': 'Cancel',
      'shareTitle': 'Share',
      'shareCopyUri': 'Copy AndVPN URI',
      'shareCopyJson': 'Copy AndVPN JSON',
      'shareCopied': 'Copied',
      'shareQrLater': 'QR code',
      'shareQrHint': 'Deferred — avoid a QR dependency until needed.',
      'shareQrDeferred': 'QR deferred — keeps the app small.',
      'shareQrCrowded': 'URI is long; QR would be hard to scan.',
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
      'settingsVersion': 'Version',
      'settingsCheckUpdates': 'Check for updates',
      'updateLater': 'Later',
      'updateMarqueeTap': 'Open update',
      'updateChecking': 'Checking for updates…',
      'updateUpToDate': 'You are on the latest version.',
      'updateAvailable': 'Update available: v{version}.',
      'updateFailed': 'Update check failed.',
      'updateMarqueeAvailable':
          'AndVPN {version} is available — tap to update',
      'languageSystem': 'System default',
      'languageHint': 'Overrides the OS language for AndVPN UI only.',
      'appearanceSystem': 'System',
      'appearanceLight': 'Light',
      'appearanceDark': 'Dark',
      'appearanceHint': 'Theme is separate from language (same as desktop).',
      'stubVpn':
          'Android: TUN + optional engine drop (no default route). iOS: NE stub only.',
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
      'homeNoProfile': '未选择配置 — 请在“配置”中导入。',
      'homeSessionOk': '已连接：API 会话 + Android TUN（有引擎则启动，否则占位）。',
      'homeSessionFail': '连接失败',
      'homeVpnPermissionDenied': '未授予 VPN 权限 — 请在系统对话框中允许。',
      'homeHeartbeatOn': '已连接，心跳运行中',
      'homeTraffic': '流量使用',
      'homeTrafficStub': '隧道上报计数后显示流量。',
      'homeDownload': '下载',
      'homeUpload': '上传',
      'configsTitle': '配置文件',
      'configsEmpty': '暂无配置。可粘贴 .andvpn JSON（v1 或 v2 清单）。',
      'configsPingAll': '全部测速',
      'configsPingStub': '测速为占位，待平台探测接入。',
      'configsPingDone': 'TCP 测速完成',
      'configsSort': '排序',
      'configsSortName': '名称',
      'configsSortNameAsc': '名称 A–Z',
      'configsSortNameDesc': '名称 Z–A',
      'configsSortProtocol': '协议',
      'configsSortRecent': '最近',
      'configsImport': '导入',
      'configsImportHint': '粘贴 .andvpn JSON（v1 配置或 v2 清单）',
      'configsImportAction': '导入',
      'configsImportOk': '已导入配置',
      'configsImportFail': '导入失败',
      'configsImportFailed': '导入失败',
      'configsRemove': '删除',
      'actionCancel': '取消',
      'actionImport': '导入',
      'cancel': '取消',
      'shareTitle': '分享',
      'shareCopyUri': '复制 AndVPN URI',
      'shareCopyJson': '复制 AndVPN JSON',
      'shareCopied': '已复制',
      'shareQrLater': '二维码',
      'shareQrHint': '暂缓 — 避免引入二维码依赖。',
      'shareQrDeferred': '二维码暂缓 — 保持应用体积小。',
      'shareQrCrowded': 'URI 过长，二维码难以扫描。',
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
      'settingsVersion': '版本',
      'settingsCheckUpdates': '检查更新',
      'updateLater': '稍后',
      'updateMarqueeTap': '打开更新',
      'updateChecking': '正在检查更新…',
      'updateUpToDate': '已是最新版本。',
      'updateAvailable': '有可用更新：v{version}。',
      'updateFailed': '检查更新失败。',
      'updateMarqueeAvailable': 'AndVPN {version} 可用 — 点按更新',
      'languageSystem': '跟随系统',
      'languageHint': '仅覆盖 AndVPN 界面语言。',
      'appearanceSystem': '系统',
      'appearanceLight': '浅色',
      'appearanceDark': '深色',
      'appearanceHint': '外观与语言分开设置（与桌面一致）。',
      'stubVpn': 'Android：TUN + 可选引擎投放（无默认路由）。iOS：仅 NE 占位。',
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
      'homeNoProfile': 'Aucun profil — importez-en un dans Configs.',
      'homeSessionOk': 'Connecté : session API + TUN Android (moteur si déposé, sinon stub).',
      'homeSessionFail': 'Échec de connexion',
      'homeVpnPermissionDenied': 'Permission VPN refusée — acceptez la boîte système.',
      'homeHeartbeatOn': 'Heartbeat actif pendant la connexion',
      'homeTraffic': 'Utilisation des données',
      'homeTrafficStub': 'Compteurs visibles quand le tunnel les rapporte.',
      'homeDownload': 'Téléchargement',
      'homeUpload': 'Envoi',
      'configsTitle': 'Profils',
      'configsEmpty': 'Aucun profil. Collez du JSON .andvpn (v1 ou manifeste v2).',
      'configsPingAll': 'Ping tout',
      'configsPingStub': 'Le ping est un placeholder jusqu’à la sonde native.',
      'configsPingDone': 'Ping TCP terminé',
      'configsSort': 'Trier',
      'configsSortName': 'Nom',
      'configsSortNameAsc': 'Nom A–Z',
      'configsSortNameDesc': 'Nom Z–A',
      'configsSortProtocol': 'Protocole',
      'configsSortRecent': 'Récent',
      'configsImport': 'Importer',
      'configsImportHint': 'Collez le JSON .andvpn (config v1 ou manifeste v2)',
      'configsImportAction': 'Importer',
      'configsImportOk': 'Profil importé',
      'configsImportFail': 'Échec import',
      'configsImportFailed': 'Échec import',
      'configsRemove': 'Supprimer',
      'actionCancel': 'Annuler',
      'actionImport': 'Importer',
      'cancel': 'Annuler',
      'shareTitle': 'Partager',
      'shareCopyUri': 'Copier l’URI AndVPN',
      'shareCopyJson': 'Copier le JSON AndVPN',
      'shareCopied': 'Copié',
      'shareQrLater': 'QR code',
      'shareQrHint': 'Différé — éviter une dépendance QR pour l’instant.',
      'shareQrDeferred': 'QR différé — garde l’app légère.',
      'shareQrCrowded': 'URI trop long ; le QR serait illisible.',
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
      'settingsVersion': 'Version',
      'settingsCheckUpdates': 'Rechercher des mises à jour',
      'updateLater': 'Plus tard',
      'updateMarqueeTap': 'Ouvrir la mise à jour',
      'updateChecking': 'Recherche de mises à jour…',
      'updateUpToDate': 'Vous utilisez la dernière version.',
      'updateAvailable': 'Mise à jour disponible : v{version}.',
      'updateFailed': 'Échec de la recherche de mise à jour.',
      'updateMarqueeAvailable':
          'AndVPN {version} est disponible — touchez pour mettre à jour',
      'languageSystem': 'Système',
      'languageHint': 'Remplace la langue OS pour l’UI AndVPN uniquement.',
      'appearanceSystem': 'Système',
      'appearanceLight': 'Clair',
      'appearanceDark': 'Sombre',
      'appearanceHint': 'Thème séparé de la langue (comme sur le bureau).',
      'stubVpn':
          'Android : TUN + dépôt moteur optionnel (pas de route par défaut). iOS : stub NE.',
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
  String get homeNoProfile => _t('homeNoProfile');
  String get homeSessionOk => _t('homeSessionOk');
  String get homeSessionFail => _t('homeSessionFail');
  String get homeVpnPermissionDenied => _t('homeVpnPermissionDenied');
  String get homeHeartbeatOn => _t('homeHeartbeatOn');
  String get homeTraffic => _t('homeTraffic');
  String get homeTrafficStub => _t('homeTrafficStub');
  String get homeDownload => _t('homeDownload');
  String get homeUpload => _t('homeUpload');
  String get configsTitle => _t('configsTitle');
  String get configsEmpty => _t('configsEmpty');
  String get configsPingAll => _t('configsPingAll');
  String get configsPingStub => _t('configsPingStub');
  String get configsPingDone => _t('configsPingDone');
  String get configsSort => _t('configsSort');
  String get configsSortName => _t('configsSortName');
  String get configsSortNameAsc => _t('configsSortNameAsc');
  String get configsSortNameDesc => _t('configsSortNameDesc');
  String get configsSortProtocol => _t('configsSortProtocol');
  String get configsSortRecent => _t('configsSortRecent');
  String get configsImport => _t('configsImport');
  String get configsImportHint => _t('configsImportHint');
  String get configsImportAction => _t('configsImportAction');
  String get configsImportOk => _t('configsImportOk');
  String get configsImportFail => _t('configsImportFail');
  String get configsImportFailed => _t('configsImportFailed');
  String configsImported(String name) => '${_t('configsImportOk')}: $name';
  String get configsRemove => _t('configsRemove');
  String get actionCancel => _t('actionCancel');
  String get actionImport => _t('actionImport');
  String get cancel => _t('cancel');
  String get shareTitle => _t('shareTitle');
  String get shareCopyUri => _t('shareCopyUri');
  String get shareCopyJson => _t('shareCopyJson');
  String get shareCopied => _t('shareCopied');
  String get shareQrLater => _t('shareQrLater');
  String get shareQrHint => _t('shareQrHint');
  String get shareQrDeferred => _t('shareQrDeferred');
  String get shareQrCrowded => _t('shareQrCrowded');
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
  String get settingsVersion => _t('settingsVersion');
  String get settingsCheckUpdates => _t('settingsCheckUpdates');
  String get updateLater => _t('updateLater');
  String get updateMarqueeTap => _t('updateMarqueeTap');
  String get updateChecking => _t('updateChecking');
  String get updateUpToDate => _t('updateUpToDate');
  String get updateFailed => _t('updateFailed');
  String updateAvailable(String version) =>
      _t('updateAvailable').replaceAll('{version}', version);
  String updateMarqueeAvailable(String version) =>
      _t('updateMarqueeAvailable').replaceAll('{version}', version);
  String get languageSystem => _t('languageSystem');
  String get languageHint => _t('languageHint');
  String get appearanceSystem => _t('appearanceSystem');
  String get appearanceLight => _t('appearanceLight');
  String get appearanceDark => _t('appearanceDark');
  String get appearanceHint => _t('appearanceHint');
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
