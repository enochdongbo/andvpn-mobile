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
      'tagline': 'Secure connection',
      'navHome': 'Connect',
      'navConfigs': 'Profiles',
      'navSettings': 'Settings',
      'homeTitle': 'Connect',
      'homeHint': 'Import a profile, then connect. Tunnel engines run on-device.',
      'homeConnect': 'Connect',
      'homeDisconnect': 'Disconnect',
      'homeConnecting': 'Connecting…',
      'homeConnected': 'Connected',
      'homeReady': 'Ready to connect',
      'homeNoProfile': 'No profile selected — import one in Profiles.',
      'homeSessionOk': 'Connected',
      'homeSessionFail': 'Connect failed',
      'homeVpnPermissionDenied':
          'VPN permission denied — allow the system VPN dialog.',
      'homeIosNePending':
          'iOS Packet Tunnel is not wired yet — Apple Developer entitlement + Xcode NE target required. Profiles and Settings still work.',
      'homeHeartbeatOn': 'Heartbeat active',
      'homeTraffic': 'Data usage',
      'homeTrafficStub': 'Counters appear when the tunnel reports traffic.',
      'homeDownload': 'Download',
      'homeUpload': 'Upload',
      'homePickProfile': 'Choose profile',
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
      'configsSortPing': 'Ping',
      'configsImport': 'Import',
      'configsImportHint': 'Paste .andvpn JSON (v1 config or v2 manifest)',
      'configsImportAction': 'Import',
      'configsImportOk': 'Profile imported',
      'configsImportFail': 'Import failed',
      'configsImportFailed': 'Import failed',
      'configsRemove': 'Remove',
      'configsRename': 'Rename',
      'configsRenameHint': 'Display name',
      'actionCancel': 'Cancel',
      'actionImport': 'Import',
      'actionSave': 'Save',
      'cancel': 'Cancel',
      'shareTitle': 'Share',
      'shareCopyUri': 'Copy AndVPN URI',
      'shareCopyJson': 'Copy AndVPN JSON',
      'shareCopied': 'Copied',
      'shareQr': 'QR code',
      'shareQrLater': 'QR code',
      'shareQrHint': 'Scan to import on another device.',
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
      'settingsSpeedTest': 'Speed test',
      'settingsAdvanced': 'Advanced',
      'settingsPrivacy': 'Privacy',
      'settingsVersion': 'Version',
      'settingsCheckUpdates': 'Check for updates',
      'settingsAbout': 'About',
      'settingsKillSwitch': 'Kill switch',
      'settingsKillSwitchHint': 'Block traffic if the tunnel drops unexpectedly.',
      'settingsEnforceRoutes': 'Enforce default route',
      'settingsEnforceRoutesHint':
          'Add 0.0.0.0/0 only with an engine that owns the TUN. Can black-hole traffic otherwise.',
      'settingsIncludeAll': 'Include all networks',
      'settingsIncludeAllHint': 'Prefer routing all destinations into the tunnel.',
      'settingsIncludeLocal': 'Include local networks',
      'settingsIncludeLocalHint': 'Also tunnel LAN / private ranges.',
      'settingsFakeDns': 'Fake DNS',
      'settingsApplyDnsV2Ray': 'Apply DNS to V2Ray',
      'settingsApplyDnsOpenVpn': 'Apply DNS to OpenVPN',
      'settingsQueryStrategy': 'Query strategy',
      'settingsRemoteDns': 'Remote DNS',
      'settingsDomesticDns': 'Domestic DNS',
      'settingsManageRules': 'Manage routing rules',
      'settingsManageRulesHint':
          'When on, engines may append AndVPN rules without dropping existing geo routing.',
      'settingsDomainStrategy': 'Domain strategy',
      'settingsRoutingNote':
          'Full rule editor matches desktop; mobile keeps strategy + manage toggle for now.',
      'settingsSubAutoUpdate': 'Auto-update subscription',
      'settingsSubAnnouncements': 'Show announcements',
      'settingsSubHwid': 'Send hardware ID',
      'settingsSubUa': 'User-Agent',
      'settingsSpeedMethod': 'Method',
      'settingsSpeedEndpoint': 'Endpoint',
      'settingsSpeedTimeout': 'Timeout',
      'settingsSpeedConcurrent': 'Concurrent probes',
      'settingsProxyShare': 'Proxy share',
      'settingsProxyShareHint': 'Expose a local SOCKS/HTTP port when the engine supports it.',
      'settingsProxySharePort': 'Share port',
      'settingsOnDemand': 'On-demand connect',
      'settingsOnDemandHint': 'Allow the OS to start the tunnel when needed (platform-dependent).',
      'settingsProtocols': 'Protocols',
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
          'Android: TUN + packet loop; default route when Enforce routes + engine. iOS: NE stub — entitlement required.',
      'stubVpnAndroid':
          'TUN + packet loop ready. Default route only when Enforce routes + engine are on.',
      'stubVpnIos':
          'Packet Tunnel scaffold only — no live tunnel until Apple Network Extension entitlement + Xcode target.',
    },
    'zh': {
      'appName': 'AndVPN',
      'tagline': '安全连接',
      'navHome': '连接',
      'navConfigs': '配置',
      'navSettings': '设置',
      'homeTitle': '连接',
      'homeHint': '导入配置后连接。隧道引擎在设备本地运行。',
      'homeConnect': '连接',
      'homeDisconnect': '断开',
      'homeConnecting': '连接中…',
      'homeConnected': '已连接',
      'homeReady': '准备连接',
      'homeNoProfile': '未选择配置 — 请在“配置”中导入。',
      'homeSessionOk': '已连接',
      'homeSessionFail': '连接失败',
      'homeVpnPermissionDenied': '未授予 VPN 权限 — 请在系统对话框中允许。',
      'homeIosNePending':
          'iOS Packet Tunnel 尚未接入 — 需要 Apple Developer entitlement 与 Xcode NE 目标。配置与设置仍可用。',
      'homeHeartbeatOn': '心跳运行中',
      'homeTraffic': '流量使用',
      'homeTrafficStub': '隧道上报计数后显示流量。',
      'homeDownload': '下载',
      'homeUpload': '上传',
      'homePickProfile': '选择配置',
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
      'configsSortPing': '延迟',
      'configsImport': '导入',
      'configsImportHint': '粘贴 .andvpn JSON（v1 配置或 v2 清单）',
      'configsImportAction': '导入',
      'configsImportOk': '已导入配置',
      'configsImportFail': '导入失败',
      'configsImportFailed': '导入失败',
      'configsRemove': '删除',
      'configsRename': '重命名',
      'configsRenameHint': '显示名称',
      'actionCancel': '取消',
      'actionImport': '导入',
      'actionSave': '保存',
      'cancel': '取消',
      'shareTitle': '分享',
      'shareCopyUri': '复制 AndVPN URI',
      'shareCopyJson': '复制 AndVPN JSON',
      'shareCopied': '已复制',
      'shareQr': '二维码',
      'shareQrLater': '二维码',
      'shareQrHint': '扫描后可在其他设备导入。',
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
      'settingsSpeedTest': '测速',
      'settingsAdvanced': '高级',
      'settingsPrivacy': '隐私',
      'settingsVersion': '版本',
      'settingsCheckUpdates': '检查更新',
      'settingsAbout': '关于',
      'settingsKillSwitch': '断网保护',
      'settingsKillSwitchHint': '隧道异常断开时阻止流量泄漏。',
      'settingsEnforceRoutes': '强制默认路由',
      'settingsEnforceRoutesHint':
          '仅在引擎接管 TUN 时添加 0.0.0.0/0，否则可能黑洞。',
      'settingsIncludeAll': '包含所有网络',
      'settingsIncludeAllHint': '优先将目的地址导入隧道。',
      'settingsIncludeLocal': '包含局域网',
      'settingsIncludeLocalHint': '同时隧道路由局域网/私有地址。',
      'settingsFakeDns': '假 DNS',
      'settingsApplyDnsV2Ray': '将 DNS 应用于 V2Ray',
      'settingsApplyDnsOpenVpn': '将 DNS 应用于 OpenVPN',
      'settingsQueryStrategy': '查询策略',
      'settingsRemoteDns': '远程 DNS',
      'settingsDomesticDns': '国内 DNS',
      'settingsManageRules': '管理路由规则',
      'settingsManageRulesHint': '开启后可追加 AndVPN 规则而不丢弃既有 geo 路由。',
      'settingsDomainStrategy': '域名策略',
      'settingsRoutingNote': '完整规则编辑与桌面一致；移动端暂保留策略与开关。',
      'settingsSubAutoUpdate': '自动更新订阅',
      'settingsSubAnnouncements': '显示公告',
      'settingsSubHwid': '发送硬件 ID',
      'settingsSubUa': 'User-Agent',
      'settingsSpeedMethod': '方式',
      'settingsSpeedEndpoint': '端点',
      'settingsSpeedTimeout': '超时',
      'settingsSpeedConcurrent': '并发探测',
      'settingsProxyShare': '代理共享',
      'settingsProxyShareHint': '引擎支持时暴露本地 SOCKS/HTTP 端口。',
      'settingsProxySharePort': '共享端口',
      'settingsOnDemand': '按需连接',
      'settingsOnDemandHint': '允许系统在需要时启动隧道（取决于平台）。',
      'settingsProtocols': '协议',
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
      'stubVpn':
          'Android：TUN + 包循环；强制路由+引擎时默认路由。iOS：NE 占位 — 需 entitlement。',
      'stubVpnAndroid': 'TUN + 包循环已就绪。仅在强制路由+引擎开启时添加默认路由。',
      'stubVpnIos':
          '仅 Packet Tunnel 脚手架 — 需 Apple Network Extension entitlement 与 Xcode 目标后才有真实隧道。',
    },
    'fr': {
      'appName': 'AndVPN',
      'tagline': 'Connexion sécurisée',
      'navHome': 'Connexion',
      'navConfigs': 'Profils',
      'navSettings': 'Réglages',
      'homeTitle': 'Connexion',
      'homeHint':
          'Importez un profil, puis connectez. Les moteurs tournent sur l’appareil.',
      'homeConnect': 'Connecter',
      'homeDisconnect': 'Déconnecter',
      'homeConnecting': 'Connexion…',
      'homeConnected': 'Connecté',
      'homeReady': 'Prêt à connecter',
      'homeNoProfile': 'Aucun profil — importez-en un dans Profils.',
      'homeSessionOk': 'Connecté',
      'homeSessionFail': 'Échec de connexion',
      'homeVpnPermissionDenied':
          'Permission VPN refusée — acceptez la boîte système.',
      'homeIosNePending':
          'Packet Tunnel iOS pas encore branché — entitlement Apple Developer + cible Xcode NE requis. Profils et Réglages restent utilisables.',
      'homeHeartbeatOn': 'Heartbeat actif',
      'homeTraffic': 'Utilisation des données',
      'homeTrafficStub': 'Compteurs visibles quand le tunnel les rapporte.',
      'homeDownload': 'Téléchargement',
      'homeUpload': 'Envoi',
      'homePickProfile': 'Choisir un profil',
      'configsTitle': 'Profils',
      'configsEmpty':
          'Aucun profil. Collez du JSON .andvpn (v1 ou manifeste v2).',
      'configsPingAll': 'Ping tout',
      'configsPingStub': 'Le ping est un placeholder jusqu’à la sonde native.',
      'configsPingDone': 'Ping TCP terminé',
      'configsSort': 'Trier',
      'configsSortName': 'Nom',
      'configsSortNameAsc': 'Nom A–Z',
      'configsSortNameDesc': 'Nom Z–A',
      'configsSortProtocol': 'Protocole',
      'configsSortRecent': 'Récent',
      'configsSortPing': 'Ping',
      'configsImport': 'Importer',
      'configsImportHint': 'Collez le JSON .andvpn (config v1 ou manifeste v2)',
      'configsImportAction': 'Importer',
      'configsImportOk': 'Profil importé',
      'configsImportFail': 'Échec import',
      'configsImportFailed': 'Échec import',
      'configsRemove': 'Supprimer',
      'configsRename': 'Renommer',
      'configsRenameHint': 'Nom affiché',
      'actionCancel': 'Annuler',
      'actionImport': 'Importer',
      'actionSave': 'Enregistrer',
      'cancel': 'Annuler',
      'shareTitle': 'Partager',
      'shareCopyUri': 'Copier l’URI AndVPN',
      'shareCopyJson': 'Copier le JSON AndVPN',
      'shareCopied': 'Copié',
      'shareQr': 'QR code',
      'shareQrLater': 'QR code',
      'shareQrHint': 'Scannez pour importer sur un autre appareil.',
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
      'settingsSpeedTest': 'Test de vitesse',
      'settingsAdvanced': 'Avancé',
      'settingsPrivacy': 'Confidentialité',
      'settingsVersion': 'Version',
      'settingsCheckUpdates': 'Rechercher des mises à jour',
      'settingsAbout': 'À propos',
      'settingsKillSwitch': 'Kill switch',
      'settingsKillSwitchHint':
          'Bloquer le trafic si le tunnel tombe de façon inattendue.',
      'settingsEnforceRoutes': 'Forcer la route par défaut',
      'settingsEnforceRoutesHint':
          'Ajoute 0.0.0.0/0 seulement si un moteur possède le TUN. Sinon black-hole possible.',
      'settingsIncludeAll': 'Inclure tous les réseaux',
      'settingsIncludeAllHint':
          'Préférer router toutes les destinations dans le tunnel.',
      'settingsIncludeLocal': 'Inclure les réseaux locaux',
      'settingsIncludeLocalHint': 'Aussi tunneliser le LAN / plages privées.',
      'settingsFakeDns': 'Fake DNS',
      'settingsApplyDnsV2Ray': 'Appliquer DNS à V2Ray',
      'settingsApplyDnsOpenVpn': 'Appliquer DNS à OpenVPN',
      'settingsQueryStrategy': 'Stratégie de requête',
      'settingsRemoteDns': 'DNS distant',
      'settingsDomesticDns': 'DNS domestique',
      'settingsManageRules': 'Gérer les règles de routage',
      'settingsManageRulesHint':
          'Si activé, les moteurs peuvent ajouter des règles AndVPN sans supprimer le geo existant.',
      'settingsDomainStrategy': 'Stratégie de domaine',
      'settingsRoutingNote':
          'L’éditeur complet suit le bureau ; mobile garde stratégie + bascule pour l’instant.',
      'settingsSubAutoUpdate': 'MàJ auto de l’abonnement',
      'settingsSubAnnouncements': 'Afficher les annonces',
      'settingsSubHwid': 'Envoyer l’ID matériel',
      'settingsSubUa': 'User-Agent',
      'settingsSpeedMethod': 'Méthode',
      'settingsSpeedEndpoint': 'Point de terminaison',
      'settingsSpeedTimeout': 'Délai',
      'settingsSpeedConcurrent': 'Sondes concurrentes',
      'settingsProxyShare': 'Partage proxy',
      'settingsProxyShareHint':
          'Exposer un port SOCKS/HTTP local si le moteur le permet.',
      'settingsProxySharePort': 'Port de partage',
      'settingsOnDemand': 'Connexion à la demande',
      'settingsOnDemandHint':
          'Autoriser l’OS à démarrer le tunnel si besoin (selon la plateforme).',
      'settingsProtocols': 'Protocoles',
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
          'Android : TUN + boucle paquets ; route défaut si Enforce + moteur. iOS : stub NE — entitlement requis.',
      'stubVpnAndroid':
          'TUN + boucle paquets prêts. Route défaut seulement si Enforce + moteur sont actifs.',
      'stubVpnIos':
          'Scaffold Packet Tunnel seulement — pas de tunnel réel sans entitlement Network Extension + cible Xcode.',
    },
  };

  String _t(String key) {
    final lang = locale.languageCode;
    return _strings[lang]?[key] ?? _strings['en']![key] ?? key;
  }

  String get appName => _t('appName');
  String get tagline => _t('tagline');
  String get navHome => _t('navHome');
  String get navConfigs => _t('navConfigs');
  String get navSettings => _t('navSettings');
  String get homeTitle => _t('homeTitle');
  String get homeHint => _t('homeHint');
  String get homeConnect => _t('homeConnect');
  String get homeDisconnect => _t('homeDisconnect');
  String get homeConnecting => _t('homeConnecting');
  String get homeConnected => _t('homeConnected');
  String get homeReady => _t('homeReady');
  String get homeNoProfile => _t('homeNoProfile');
  String get homeSessionOk => _t('homeSessionOk');
  String get homeSessionFail => _t('homeSessionFail');
  String get homeVpnPermissionDenied => _t('homeVpnPermissionDenied');
  String get homeIosNePending => _t('homeIosNePending');
  String get homeHeartbeatOn => _t('homeHeartbeatOn');
  String get homeTraffic => _t('homeTraffic');
  String get homeTrafficStub => _t('homeTrafficStub');
  String get homeDownload => _t('homeDownload');
  String get homeUpload => _t('homeUpload');
  String get homePickProfile => _t('homePickProfile');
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
  String get configsSortPing => _t('configsSortPing');
  String get configsImport => _t('configsImport');
  String get configsImportHint => _t('configsImportHint');
  String get configsImportAction => _t('configsImportAction');
  String get configsImportOk => _t('configsImportOk');
  String get configsImportFail => _t('configsImportFail');
  String get configsImportFailed => _t('configsImportFailed');
  String configsImported(String name) => '${_t('configsImportOk')}: $name';
  String get configsRemove => _t('configsRemove');
  String get configsRename => _t('configsRename');
  String get configsRenameHint => _t('configsRenameHint');
  String get actionCancel => _t('actionCancel');
  String get actionImport => _t('actionImport');
  String get actionSave => _t('actionSave');
  String get cancel => _t('cancel');
  String get shareTitle => _t('shareTitle');
  String get shareCopyUri => _t('shareCopyUri');
  String get shareCopyJson => _t('shareCopyJson');
  String get shareCopied => _t('shareCopied');
  String get shareQr => _t('shareQr');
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
  String get settingsSpeedTest => _t('settingsSpeedTest');
  String get settingsAdvanced => _t('settingsAdvanced');
  String get settingsPrivacy => _t('settingsPrivacy');
  String get settingsVersion => _t('settingsVersion');
  String get settingsCheckUpdates => _t('settingsCheckUpdates');
  String get settingsAbout => _t('settingsAbout');
  String get settingsKillSwitch => _t('settingsKillSwitch');
  String get settingsKillSwitchHint => _t('settingsKillSwitchHint');
  String get settingsEnforceRoutes => _t('settingsEnforceRoutes');
  String get settingsEnforceRoutesHint => _t('settingsEnforceRoutesHint');
  String get settingsIncludeAll => _t('settingsIncludeAll');
  String get settingsIncludeAllHint => _t('settingsIncludeAllHint');
  String get settingsIncludeLocal => _t('settingsIncludeLocal');
  String get settingsIncludeLocalHint => _t('settingsIncludeLocalHint');
  String get settingsFakeDns => _t('settingsFakeDns');
  String get settingsApplyDnsV2Ray => _t('settingsApplyDnsV2Ray');
  String get settingsApplyDnsOpenVpn => _t('settingsApplyDnsOpenVpn');
  String get settingsQueryStrategy => _t('settingsQueryStrategy');
  String get settingsRemoteDns => _t('settingsRemoteDns');
  String get settingsDomesticDns => _t('settingsDomesticDns');
  String get settingsManageRules => _t('settingsManageRules');
  String get settingsManageRulesHint => _t('settingsManageRulesHint');
  String get settingsDomainStrategy => _t('settingsDomainStrategy');
  String get settingsRoutingNote => _t('settingsRoutingNote');
  String get settingsSubAutoUpdate => _t('settingsSubAutoUpdate');
  String get settingsSubAnnouncements => _t('settingsSubAnnouncements');
  String get settingsSubHwid => _t('settingsSubHwid');
  String get settingsSubUa => _t('settingsSubUa');
  String get settingsSpeedMethod => _t('settingsSpeedMethod');
  String get settingsSpeedEndpoint => _t('settingsSpeedEndpoint');
  String get settingsSpeedTimeout => _t('settingsSpeedTimeout');
  String get settingsSpeedConcurrent => _t('settingsSpeedConcurrent');
  String get settingsProxyShare => _t('settingsProxyShare');
  String get settingsProxyShareHint => _t('settingsProxyShareHint');
  String get settingsProxySharePort => _t('settingsProxySharePort');
  String get settingsOnDemand => _t('settingsOnDemand');
  String get settingsOnDemandHint => _t('settingsOnDemandHint');
  String get settingsProtocols => _t('settingsProtocols');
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
  String get stubVpnAndroid => _t('stubVpnAndroid');
  String get stubVpnIos => _t('stubVpnIos');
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
