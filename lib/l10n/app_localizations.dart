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
      'importConfirmTitle': 'Add this profile?',
      'importConfirmServer': 'Server',
      'importConfirmReplaces': 'This replaces your saved profile "{name}".',
      'importConfirmTrust': 'Only add profiles from someone you trust.',
      'importConfirmAdd': 'Add',
      'updatesAutomatic': 'Update automatically',
      'updatesAutomaticHint': 'On Wi-Fi, and never while a VPN is connected',
      'protocolNotYet': 'Not available yet',
      'protocolNotYetHint': 'You can still try it',
      'releasesOpenPage': 'Open the release page',
      'releasesTitle': 'All versions',
      'releasesHint': 'Go back if a new version does not work',
      'releasesInstalled': 'Installed',
      'releasesInstallThis': 'Install this version',
      'releasesDownload': 'Download',
      'releasesRetry': 'Try again',
      'releasesFailed': 'Could not load the list. Check your internet and try again.',
      'releasesGoBackTitle': 'Go back to {version}',
      'releasesGoBackSteps': 'Android cannot install an older version over a newer one.\n\n1. Keep your AndVPN file or QR code: removing the app deletes your profiles.\n2. Tap Download and wait for it to finish.\n3. Uninstall AndVPN.\n4. Open the downloaded file to install it, then add your profile again.',
      'appName': 'AndVPN',
      'tagline': 'One client. Every protocol.',
      'navHome': 'Connect',
      'navConfigs': 'Profiles',
      'navServers': 'Servers',
      'navSettings': 'Settings',
      'homeTitle': 'Connect',
      'homeHint':
          'Import a profile, then connect. Tunnel engines run on-device.',
      'homeConnect': 'Connect',
      'homeDisconnect': 'Disconnect',
      'homeConnecting': 'Connecting…',
      'homeConnected': 'Connected',
      'homeConnectedNoDefaultRoute':
          'V2Ray is connected, but internet traffic is not routed through it. Enable Enforce default route in Tunnel settings.',
      'homeReady': 'Ready to connect',
      'homeNoProfile': 'No profile selected — import one in Profiles.',
      'homeImportHint': 'Add a profile with + or the QR button to connect.',
      'homeSessionOk': 'Connected',
      'homeSessionFail': 'Connect failed',
      'homeVpnPermissionDenied':
          'VPN permission denied — allow the system VPN dialog.',
      'homeHeartbeatOn': 'Heartbeat active',
      'homeTraffic': 'Data usage',
      'homeTrafficStub': 'Counters appear when the tunnel reports traffic.',
      'homeTrafficDetailsNote':
          'Today and packet totals appear when the tunnel provides them.',
      'homeTrafficLive': 'Live from tunnel',
      'homeDownload': 'Download',
      'homeUpload': 'Upload',
      'homePickProfile': 'Choose profile',
      'homeDuration': 'Session {duration}',
      'connectProtocol': 'Connection',
      'connectServer': 'Server',
      'connectDnsChip': 'DNS',
      'connectRoutingChip': 'Routing',
      'connectDuration': 'Duration',
      'connectReceived': 'Received',
      'connectSent': 'Sent',
      'connectSession': 'This connection',
      'connectToday': 'Today',
      'connectPackets': 'Packets',
      'connectPrivacy': 'Privacy Policy',
      'connectSwitchToV2Ray': 'Switch to V2Ray & Connect',
      'homeProtected': 'Your traffic is going through AndVPN.',
      'homeTapToConnect': 'Tap Connect to start.',
      'homeConnectingHint': 'This can take up to a minute.',
      'connectCancelled': 'Connection cancelled',
      'errorNoHandshake':
          'The server did not answer. Try V2Ray or mobile data. If it keeps failing, contact support.',
      'errorTimedOut':
          'No answer in time. Try another protocol or another network.',
      'errorNotSupported':
          'This phone cannot use this connection type. Please choose another one.',
      'protocolUnsupported': 'Not supported on this phone',
      'protocolAuto': 'Automatic',
      'protocolAutoShort': 'Auto',
      'protocolAutoHint': 'Tries the next type when one gets no answer',
      'connectSwitched':
          'Connected with {name}. This network blocked your first choice.',
      'homeConnectedWith': 'Connected with {name}',
      'homeConnectingWith': 'Connecting with {name}',
      'usageToday': 'Today',
      'usageWeek': 'Last 7 days',
      'usageMonth': 'Last 30 days',
      'usageAll': 'All time',
      'usageEmpty': 'No data used in this period yet.',
      'connectNoAnswer': 'No answer on this network',
      'connectTryingAnotherWay':
          'This network is slow to answer. Trying another way…',
      'connectAllBlocked':
          'Could not connect on this network. Try mobile data or another Wi-Fi.',
      'protocolChoose': 'Connection type',
      'protocolConfigured': 'Configured on this profile',
      'protocolPlanned': 'Not in this profile',
      'serversTitle': 'Locations',
      'serversSubtitle': 'Choose where your connection goes out.',
      'serversNeedProfile': 'Import and select a profile to see its servers.',
      'serversEmpty': 'No servers yet — import a config in Profiles.',
      'serversPrimaryPlaceholder': 'Primary Server',
      'serversFallbackNotice':
          'The list of locations could not be loaded. Showing the main server.',
      'serversApiOnlyNotice': 'Add a profile to choose a server.',
      'serversLoadError': 'Could not load live locations',
      'serversRefresh': 'Refresh locations',
      'serversCurrent': 'Current',
      'serversLoad': 'Load',
      'configsSubtitle': 'Profiles are saved on this device only.',
      'subscriptionTitle': 'Subscription',
      'subscriptionEmpty': 'No profile yet',
      'subscriptionImportCta': 'Import config',
      'configsSwitchTitle': 'Switch profile?',
      'configsSwitchBody':
          'AndVPN is connected. Switching to “{name}” will disconnect the current tunnel first.',
      'configsSwitchConfirm': 'Disconnect & switch',
      'configsRenameBlocked':
          'Disconnect or switch to another profile before renaming the connected one.',
      'subscriptionNoExpiry': 'No expiry',
      'subscriptionExpired': 'Expired',
      'subscriptionExpiredOn': 'Expired {date}',
      'subscriptionExpiresToday': 'Expires today',
      'subscriptionExpiresOn': 'Expires {date}',
      'subscriptionDayLeft': '1 day left',
      'subscriptionDaysLeft': '{n} days left',
      'settingsHubHint': 'Connection, privacy and app options.',
      'settingsNetworkGroup': 'Network',
      'settingsAppGroup': 'App',
      'settingsNavTunnelHint':
          'Kill switch and what traffic enters the tunnel.',
      'settingsNavDnsHint': 'Resolvers, FakeDNS, and DNS options.',
      'settingsNavRoutingHint': 'Which sites use the VPN.',
      'settingsNavSubscriptionHint': 'Updates and announcements.',
      'settingsNavSpeedTestHint': 'How server speed is measured.',
      'settingsNavAdvancedHint': 'Proxy sharing and on-demand preferences.',
      'settingsNavAboutHint': 'Version, privileges, privacy, and backends.',
      'settingsDnsOptions': 'DNS options',
      'settingsDnsServers': 'DNS servers',
      'settingsAddDnsServer': 'Add DNS server',
      'settingsDnsAddress': 'Address',
      'settingsDnsTransport': 'Transport',
      'settingsDnsServersHint':
          'Saved on this device. Engine support for custom DNS servers is not wired yet.',
      'settingsDnsOptionsHint': 'Engine logging and fallback behaviour.',
      'settingsDnsLog': 'DNS log',
      'settingsDnsLogHint': 'Tag DNS queries in core logs when supported.',
      'settingsDnsDisableCache': 'Disable cache',
      'settingsDnsDisableCacheHint': 'Skip DNS response caching.',
      'settingsDnsDisableFallback': 'Disable fallback',
      'settingsDnsDisableFallbackHint':
          'Do not fall back to other DNS servers.',
      'settingsDnsDisableFallbackIfMatch': 'Disable fallback if match',
      'settingsDnsDisableFallbackIfMatchHint':
          'Skip fallback when a domain rule already matched.',
      'settingsGeoAssets': 'Geo assets',
      'settingsGeoAssetsHint':
          'Import or download geosite.dat and geoip.dat to private storage. '
              'Mobile tunnel engines do not consume these staged files yet.',
      'settingsGeoSource': 'Geosite GitHub repository',
      'settingsGeoSourceHint': 'owner/repository; used for geosite.dat',
      'settingsGeoUrl': 'Import URL',
      'settingsGeoUrlHint':
          'HTTPS URL ending in geoip.dat, geosite.dat, or dlc.dat',
      'settingsGeoAssetMissing': 'Not staged',
      'settingsGeoAssetStored': 'Staged locally: {name} ({size})',
      'settingsGeoAssetProgress': 'Downloading {name}: {received} / {total}',
      'settingsGeoAssetsDownloaded': 'Staged {assets}.',
      'settingsGeoAssetError': 'Geo asset operation failed: {error}',
      'settingsGeoImportUrl': 'Import from URL',
      'settingsGeoImportFile': 'Import from file',
      'settingsGeoDownload': 'Download assets',
      'settingsAboutBody':
          'AndVPN is developed by EKD Digital, a faith-driven software company creating ethical, innovative technology that serves businesses, communities, and people worldwide.',
      'settingsCompanyWebsite': 'Visit website',
      'settingsPrivileges': 'Privileges',
      'settingsPrivilegesBodyMobile':
          'Android asks once for VPN permission to create the tunnel. iOS requires a Network Extension entitlement before a live Packet Tunnel can run.',
      'settingsHelper': 'AndVPN Helper',
      'settingsHelperUnavailable': 'Unavailable',
      'settingsHelperUnavailableMobile':
          'Desktop helper is not used on mobile — the OS VPN permission covers tunnel control.',
      'settingsPrivacyHint': 'How AndVPN handles your data.',
      'settingsProtocolsHint':
          'WireGuard and OpenVPN use bundled Android engines. V2Ray needs an engine package; other protocols are not implemented yet.',
      'configsTitle': 'Profiles',
      'configsEmpty':
          'No profiles yet. Open your AndVPN file, scan its QR code or paste its link.',
      'configsPingAll': 'Ping all',
      'configsPingStub':
          'Ping is a placeholder until the platform probe lands.',
      'configsPingDone': '{ok} of {n} answered. UDP types cannot be pinged.',
      'configsRemoveCopies': 'Remove {n} extra copies',
      'configsRemoveCopiesBody': 'One of each profile is kept, with its name.',
      'configsSort': 'Sort',
      'configsSortName': 'Name',
      'configsSortNameAsc': 'Name A–Z',
      'configsSortNameDesc': 'Name Z–A',
      'configsSortProtocol': 'Protocol',
      'configsSortRecent': 'Recent',
      'configsSortPing': 'Ping',
      'configsImport': 'Import',
      'configsImportHint':
          'Paste .andvpn JSON, andvpn:// URI, or share link (vmess/vless/…). Scan a QR elsewhere, then paste here.',
      'configsImportAction': 'Import',
      'configsImportOk': 'Profile imported',
      'configsImportFail': 'Import failed',
      'configsImportFailed': 'Import failed',
      'configsImportClipboard': 'Paste clipboard',
      'configsImportClipboardEmpty': 'Clipboard is empty',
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
      'shareCopyProtocolConfig': 'Copy {protocol} config',
      'shareCopied': 'Copied',
      'shareQr': 'QR code',
      'shareQrLater': 'QR code',
      'shareQrHint': 'Scan to import on another device.',
      'shareQrDeferred': 'QR deferred — keeps the app small.',
      'shareQrCrowded': 'URI is long; QR would be hard to scan.',
      'shareExportFile': 'Export .andvpn file',
      'shareExported': 'Shared / exported.',
      'shareExportFailed': 'Could not export the file.',
      'importTitle': 'Add a profile',
      'importHint':
          'Pick one way to import. Each import is saved as its own profile — nothing is overwritten.',
      'importFileTitle': 'Import file / Open .andvpn',
      'importFileSub':
          '.andvpn, WireGuard .conf or OpenVPN .ovpn — or Open with AndVPN from Files',
      'importScanTitle': 'Scan QR code',
      'importScanSub': 'Use your camera',
      'importImageTitle': 'Upload QR image',
      'importImageSub': 'PNG / JPG of the QR code — no camera needed',
      'importOr': 'or paste',
      'importPasteLabel': 'Paste config or andvpn:// link',
      'importPastePlaceholder': 'andvpn://… or { … } or [Interface] / [Peer] …',
      'importApply': 'Import pasted config',
      'qrHint': 'Point your camera at the QR code from the AndVPN dashboard.',
      'qrCameraUnavailable':
          'Camera unavailable. Check camera permission or try again.',
      'qrRetry': 'Retry camera',
      'qrAllowCamera': 'Allow camera access',
      'qrOpenSettings': 'Open app settings',
      'qrSettingsUnavailable': 'Could not open app settings.',
      'qrPermissionStillDenied':
          'Camera permission is still denied. Try again or open app settings.',
      'qrPermissionRequestFailed': 'Could not request camera permission.',
      'qrChooseImage': 'Use a QR image instead',
      'qrClose': 'Close',
      'qrNotFound': 'No QR code found in that image.',
      'qrBadImage': 'Could not read that image file.',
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
      'settingsKillSwitchHint':
          'Block traffic if the tunnel drops unexpectedly.',
      'settingsEnforceRoutes': 'Enforce default route',
      'settingsEnforceRoutesHint':
          'Route internet traffic through the VPN. Turn off only if you intentionally want split routing.',
      'settingsIncludeAll': 'Include all networks',
      'settingsIncludeAllHint':
          'Prefer routing all destinations into the tunnel.',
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
      'settingsRoutingRules': 'Rules',
      'settingsRoutingRulesEmpty': 'No custom rules yet',
      'settingsRoutingRulesCount': '{count} rules',
      'settingsRuleAdd': 'Add rule',
      'settingsRuleEdit': 'Edit rule',
      'settingsRuleName': 'Name',
      'settingsRuleAction': 'Action',
      'settingsRuleDomains': 'Domains',
      'settingsRuleIps': 'IPs / CIDRs',
      'settingsRuleGeosite': 'Geosite',
      'settingsRuleGeoip': 'GeoIP',
      'settingsRulePort': 'Port',
      'settingsRuleProtocol': 'Protocol',
      'settingsRuleNetwork': 'Network',
      'settingsRoutingNote':
          'Routing criteria are saved on this device. Native tunnel support is incomplete; geo asset actions only record intent.',
      'settingsSubAutoUpdate': 'Auto-update subscription',
      'settingsSubAnnouncements': 'Show announcements',
      'settingsSubHwid': 'Send hardware ID',
      'settingsSubUa': 'User-Agent',
      'settingsSpeedMethod': 'Method',
      'settingsSpeedEndpoint': 'Endpoint',
      'settingsSpeedTimeout': 'Timeout',
      'settingsSpeedConcurrent': 'Concurrent probes',
      'settingsProxyShare': 'Proxy share',
      'settingsProxyShareHint':
          'Expose a local SOCKS/HTTP port when the engine supports it.',
      'settingsProxySharePort': 'Share port',
      'settingsOnDemand': 'On-demand connect',
      'settingsOnDemandHint':
          'Allow the OS to start the tunnel when needed (platform-dependent).',
      'settingsProtocols': 'Protocols',
      'updateLater': 'Later',
      'updateNow': 'Update',
      'updateMarqueeTap': 'Download and install update',
      'updateChecking': 'Checking for updates…',
      'updateUpToDate': 'You are on the latest version.',
      'updateAvailable': 'Update available: v{version}.',
      'updateFailed': 'Update check failed.',
      'updateMarqueeAvailable': 'AndVPN {version} is available — tap to update',
      'updateDownloading': 'Downloading update…',
      'updateDownloadingProgress': 'Downloading update: {progress}%',
      'updateInstallPermission':
          'Allow AndVPN to install apps in Settings, then tap update again.',
      'updateInstallerOpened': 'Confirm the update in Android’s installer.',
      'updateInstallFailed':
          'Could not install the update. Check your internet and try again.',
      'languageSystem': 'System default',
      'languageHint': 'The language of this app.',
      'appearanceSystem': 'System',
      'appearanceLight': 'Light',
      'appearanceDark': 'Dark',
      'appearanceHint': 'Light, dark, or the same as your device.',
    },
    'zh': {
      'importConfirmTitle': '添加此配置？',
      'importConfirmServer': '服务器',
      'importConfirmReplaces': '这将替换已保存的配置“{name}”。',
      'importConfirmTrust': '仅添加来自可信来源的配置。',
      'importConfirmAdd': '添加',
      'updatesAutomatic': '自动更新',
      'updatesAutomaticHint': '仅在 Wi-Fi 下，连接 VPN 时从不更新',
      'protocolNotYet': '暂不可用',
      'protocolNotYetHint': '仍可尝试',
      'releasesOpenPage': '打开发布页面',
      'releasesTitle': '所有版本',
      'releasesHint': '新版本有问题时可退回',
      'releasesInstalled': '已安装',
      'releasesInstallThis': '安装此版本',
      'releasesDownload': '下载',
      'releasesRetry': '重试',
      'releasesFailed': '无法加载列表。请检查网络后重试。',
      'releasesGoBackTitle': '退回到 {version}',
      'releasesGoBackSteps': 'Android 无法在新版本上直接安装旧版本。\n\n1. 请保留你的 AndVPN 文件或二维码：卸载应用会删除配置。\n2. 点“下载”，等待下载完成。\n3. 卸载 AndVPN。\n4. 打开下载的文件进行安装，然后重新添加配置。',
      'appName': 'AndVPN',
      'tagline': '一个客户端，全部协议。',
      'navHome': '连接',
      'navConfigs': '配置',
      'navServers': '服务器',
      'navSettings': '设置',
      'homeTitle': '连接',
      'homeHint': '导入配置后连接。隧道引擎在设备本地运行。',
      'homeConnect': '连接',
      'homeDisconnect': '断开',
      'homeConnecting': '连接中…',
      'homeConnected': '已连接',
      'homeConnectedNoDefaultRoute':
          'V2Ray 已连接，但互联网流量未通过它路由。请在隧道设置中启用“强制默认路由”。',
      'homeReady': '准备连接',
      'homeNoProfile': '未选择配置 — 请在“配置”中导入。',
      'homeImportHint': '点 + 或二维码按钮添加配置后即可连接。',
      'homeSessionOk': '已连接',
      'homeSessionFail': '连接失败',
      'homeVpnPermissionDenied': '未授予 VPN 权限 — 请在系统对话框中允许。',
      'homeHeartbeatOn': '心跳运行中',
      'homeTraffic': '流量使用',
      'homeTrafficStub': '隧道上报计数后显示流量。',
      'homeTrafficDetailsNote': '隧道提供时显示今日流量和数据包总数。',
      'homeTrafficLive': '隧道实时',
      'homeDownload': '下载',
      'homeUpload': '上传',
      'homePickProfile': '选择配置',
      'homeDuration': '会话 {duration}',
      'connectProtocol': '连接方式',
      'connectServer': '服务器',
      'connectDnsChip': 'DNS',
      'connectRoutingChip': '路由',
      'connectDuration': '时长',
      'connectReceived': '接收',
      'connectSent': '发送',
      'connectSession': '本次连接',
      'connectToday': '今日',
      'connectPackets': '数据包',
      'connectPrivacy': '隐私政策',
      'connectSwitchToV2Ray': '切换到 V2Ray 并连接',
      'homeProtected': '您的网络流量正通过 AndVPN。',
      'homeTapToConnect': '点按“连接”开始。',
      'homeConnectingHint': '最长可能需要一分钟。',
      'connectCancelled': '已取消连接',
      'errorNoHandshake': '服务器没有响应。请尝试 V2Ray 或移动数据。若仍失败，请联系客服。',
      'errorTimedOut': '长时间没有响应。请尝试其他协议或网络。',
      'errorNotSupported': '此手机不支持此连接方式，请选择其他方式。',
      'protocolUnsupported': '此手机不支持',
      'protocolAuto': '自动',
      'protocolAutoShort': '自动',
      'protocolAutoHint': '当某种方式没有响应时尝试下一种',
      'connectSwitched': '已通过 {name} 连接。此网络阻止了您首选的方式。',
      'homeConnectedWith': '已通过 {name} 连接',
      'homeConnectingWith': '正在通过 {name} 连接',
      'usageToday': '今天',
      'usageWeek': '最近 7 天',
      'usageMonth': '最近 30 天',
      'usageAll': '全部',
      'usageEmpty': '此时间段内暂无数据使用。',
      'connectNoAnswer': '此网络没有响应',
      'connectTryingAnotherWay': '此网络响应较慢，正在尝试其他方式…',
      'connectAllBlocked': '无法在此网络上连接。请尝试移动数据或其他 Wi-Fi。',
      'protocolChoose': '连接方式',
      'protocolConfigured': '此配置已包含',
      'protocolPlanned': '此配置未包含',
      'serversTitle': '节点',
      'serversSubtitle': '选择连接的出口位置。',
      'serversNeedProfile': '导入并选择配置后可查看服务器列表。',
      'serversEmpty': '暂无服务器 — 请在配置中导入。',
      'serversPrimaryPlaceholder': '主服务器',
      'serversFallbackNotice': '无法加载位置列表，显示主服务器。',
      'serversApiOnlyNotice': '添加配置后即可选择服务器。',
      'serversLoadError': '无法加载实时位置',
      'serversRefresh': '刷新位置',
      'serversCurrent': '当前',
      'serversLoad': '负载',
      'configsSubtitle': '配置仅保存在本设备上。',
      'subscriptionTitle': '订阅',
      'subscriptionEmpty': '暂无配置',
      'subscriptionImportCta': '导入配置',
      'configsSwitchTitle': '切换配置？',
      'configsSwitchBody': 'AndVPN 已连接。切换到“{name}”会先断开当前隧道。',
      'configsSwitchConfirm': '断开并切换',
      'configsRenameBlocked': '请先断开或切换到其他配置，再重命名当前已连接的配置。',
      'subscriptionNoExpiry': '无到期',
      'subscriptionExpired': '已过期',
      'subscriptionExpiredOn': '已于 {date} 过期',
      'subscriptionExpiresToday': '今天到期',
      'subscriptionExpiresOn': '到期 {date}',
      'subscriptionDayLeft': '剩余 1 天',
      'subscriptionDaysLeft': '剩余 {n} 天',
      'settingsHubHint': '打开分类。每页只做一件事 — 连接、DNS、路由或应用信息。',
      'settingsNetworkGroup': '网络',
      'settingsAppGroup': '应用',
      'settingsNavTunnelHint': '断网保护与进入隧道的流量。',
      'settingsNavDnsHint': '解析器、FakeDNS 与 DNS 选项。',
      'settingsNavRoutingHint': '域名策略、规则与 geo 资源。',
      'settingsNavSubscriptionHint': '更新与公告。',
      'settingsNavSpeedTestHint': '如何测量服务器速度。',
      'settingsNavAdvancedHint': '代理共享与按需偏好。',
      'settingsNavAboutHint': '版本、权限、隐私与协议后端。',
      'settingsDnsOptions': 'DNS 选项',
      'settingsDnsServers': 'DNS 服务器',
      'settingsAddDnsServer': '添加 DNS 服务器',
      'settingsDnsAddress': '地址',
      'settingsDnsTransport': '传输方式',
      'settingsDnsServersHint': '保存在此设备上。自定义 DNS 服务器尚未接入引擎。',
      'settingsDnsOptionsHint': '引擎日志与回退行为。',
      'settingsDnsLog': 'DNS 日志',
      'settingsDnsLogHint': '支持时在核心日志中标记 DNS 查询。',
      'settingsDnsDisableCache': '禁用缓存',
      'settingsDnsDisableCacheHint': '跳过 DNS 响应缓存。',
      'settingsDnsDisableFallback': '禁用回退',
      'settingsDnsDisableFallbackHint': '不回退到其他 DNS 服务器。',
      'settingsDnsDisableFallbackIfMatch': '匹配时禁用回退',
      'settingsDnsDisableFallbackIfMatchHint': '域名规则已匹配时跳过回退。',
      'settingsGeoAssets': 'Geo 资源',
      'settingsGeoAssetsHint':
          '将 geosite.dat 和 geoip.dat 导入或下载到应用私有存储。移动端隧道引擎目前不会读取这些暂存文件。',
      'settingsGeoSource': 'Geosite GitHub 仓库',
      'settingsGeoSourceHint': 'owner/repository；用于 geosite.dat',
      'settingsGeoUrl': '导入 URL',
      'settingsGeoUrlHint': 'HTTPS 链接须以 geoip.dat、geosite.dat 或 dlc.dat 结尾',
      'settingsGeoAssetMissing': '尚未暂存',
      'settingsGeoAssetStored': '已暂存 {name}（{size}）',
      'settingsGeoAssetProgress': '正在下载 {name}：{received} / {total}',
      'settingsGeoAssetsDownloaded': '已暂存 {assets}。',
      'settingsGeoAssetError': 'Geo 资源操作失败：{error}',
      'settingsGeoImportUrl': '从 URL 导入',
      'settingsGeoImportFile': '从文件导入',
      'settingsGeoDownload': '下载资源',
      'settingsAboutBody':
          'AndVPN 由 EKD Digital 开发。我们是一家以信仰为驱动的软件公司，打造服务企业、社区与全球用户的伦理创新技术。',
      'settingsCompanyWebsite': '访问网站',
      'settingsPrivileges': '权限',
      'settingsPrivilegesBodyMobile':
          'Android 会一次性请求 VPN 权限以创建隧道。iOS 需 Network Extension entitlement 后才能运行真实 Packet Tunnel。',
      'settingsHelper': 'AndVPN Helper',
      'settingsHelperUnavailable': '不可用',
      'settingsHelperUnavailableMobile': '移动端不使用桌面 Helper — 系统 VPN 权限负责隧道控制。',
      'settingsPrivacyHint': 'AndVPN 如何处理你的数据。',
      'settingsProtocolsHint':
          'WireGuard 和 OpenVPN 使用应用内置的 Android 引擎。V2Ray 需要引擎包；其他协议尚未实现。',
      'configsTitle': '配置文件',
      'configsEmpty': '暂无配置。请打开 AndVPN 文件、扫描二维码或粘贴链接。',
      'configsPingAll': '全部测速',
      'configsPingStub': '测速为占位，待平台探测接入。',
      'configsPingDone': '{n} 个中有 {ok} 个有响应。UDP 类型无法测速。',
      'configsRemoveCopies': '删除 {n} 个重复项',
      'configsRemoveCopiesBody': '每个配置保留一份，名称不变。',
      'configsSort': '排序',
      'configsSortName': '名称',
      'configsSortNameAsc': '名称 A–Z',
      'configsSortNameDesc': '名称 Z–A',
      'configsSortProtocol': '协议',
      'configsSortRecent': '最近',
      'configsSortPing': '延迟',
      'configsImport': '导入',
      'configsImportHint':
          '粘贴 .andvpn JSON、andvpn:// 或分享链接（vmess/vless/…）。可先用系统相机扫码再粘贴。',
      'configsImportAction': '导入',
      'configsImportOk': '已导入配置',
      'configsImportFail': '导入失败',
      'configsImportFailed': '导入失败',
      'configsImportClipboard': '粘贴剪贴板',
      'configsImportClipboardEmpty': '剪贴板为空',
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
      'shareCopyProtocolConfig': '复制 {protocol} 配置',
      'shareCopied': '已复制',
      'shareQr': '二维码',
      'shareQrLater': '二维码',
      'shareQrHint': '扫描后可在其他设备导入。',
      'shareQrDeferred': '二维码暂缓 — 保持应用体积小。',
      'shareQrCrowded': 'URI 过长，二维码难以扫描。',
      'shareExportFile': '导出 .andvpn 文件',
      'shareExported': '已分享/导出。',
      'shareExportFailed': '无法导出文件。',
      'importTitle': '添加配置',
      'importHint': '选择一种导入方式。每次导入都会另存为独立配置，不会覆盖已有项。',
      'importFileTitle': '导入文件 / 打开 .andvpn',
      'importFileSub':
          '.andvpn、WireGuard .conf 或 OpenVPN .ovpn — 也可在文件中用 AndVPN 打开',
      'importScanTitle': '扫描二维码',
      'importScanSub': '使用相机',
      'importImageTitle': '上传二维码图片',
      'importImageSub': '二维码的 PNG / JPG — 无需相机',
      'importOr': '或粘贴',
      'importPasteLabel': '粘贴配置或 andvpn:// 链接',
      'importPastePlaceholder': 'andvpn://… 或 { … } 或 [Interface] / [Peer] …',
      'importApply': '导入粘贴的配置',
      'qrHint': '将相机对准 AndVPN 控制台的二维码。',
      'qrCameraUnavailable': '相机不可用。请检查相机权限或重试。',
      'qrRetry': '重试相机',
      'qrAllowCamera': '允许访问相机',
      'qrOpenSettings': '打开应用设置',
      'qrSettingsUnavailable': '无法打开应用设置。',
      'qrPermissionStillDenied': '相机权限仍未授予。请重试或打开应用设置。',
      'qrPermissionRequestFailed': '无法请求相机权限。',
      'qrChooseImage': '改用二维码图片',
      'qrClose': '关闭',
      'qrNotFound': '图片中未找到二维码。',
      'qrBadImage': '无法读取该图片。',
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
      'settingsEnforceRoutesHint': '通过 VPN 路由互联网流量。仅在需要分流时关闭。',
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
      'settingsRoutingRules': '规则',
      'settingsRoutingRulesEmpty': '暂无自定义规则',
      'settingsRoutingRulesCount': '{count} 条规则',
      'settingsRuleAdd': '添加规则',
      'settingsRuleEdit': '编辑规则',
      'settingsRuleName': '名称',
      'settingsRuleAction': '动作',
      'settingsRuleDomains': '域名',
      'settingsRuleIps': 'IP / CIDR',
      'settingsRuleGeosite': 'Geosite',
      'settingsRuleGeoip': 'GeoIP',
      'settingsRulePort': '端口',
      'settingsRuleProtocol': '协议',
      'settingsRuleNetwork': '网络',
      'settingsRoutingNote': '路由条件保存在本机。原生隧道支持尚不完整；Geo 资源操作仅记录意图。',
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
      'updateNow': '立即更新',
      'updateMarqueeTap': '下载并安装更新',
      'updateChecking': '正在检查更新…',
      'updateUpToDate': '已是最新版本。',
      'updateAvailable': '有可用更新：v{version}。',
      'updateFailed': '检查更新失败。',
      'updateMarqueeAvailable': 'AndVPN {version} 可用 — 点按更新',
      'updateDownloading': '正在下载更新…',
      'updateDownloadingProgress': '正在下载更新：{progress}%',
      'updateInstallPermission': '请在设置中允许 AndVPN 安装应用，然后再次点击更新。',
      'updateInstallerOpened': '请在 Android 安装程序中确认更新。',
      'updateInstallFailed': '无法安装更新。请检查网络后重试。',
      'languageSystem': '跟随系统',
      'languageHint': '本应用的语言。',
      'appearanceSystem': '系统',
      'appearanceLight': '浅色',
      'appearanceDark': '深色',
      'appearanceHint': '浅色、深色或跟随系统。',
    },
    'fr': {
      'importConfirmTitle': 'Ajouter ce profil ?',
      'importConfirmServer': 'Serveur',
      'importConfirmReplaces': 'Cela remplace votre profil « {name} ».',
      'importConfirmTrust': 'N’ajoutez que des profils venant d’une personne de confiance.',
      'importConfirmAdd': 'Ajouter',
      'updatesAutomatic': 'Mise à jour automatique',
      'updatesAutomaticHint': 'En Wi-Fi, et jamais pendant qu’un VPN est connecté',
      'protocolNotYet': 'Pas encore disponible',
      'protocolNotYetHint': 'Vous pouvez essayer quand même',
      'releasesOpenPage': 'Ouvrir la page des versions',
      'releasesTitle': 'Toutes les versions',
      'releasesHint': 'Revenir en arrière si une version pose problème',
      'releasesInstalled': 'Installée',
      'releasesInstallThis': 'Installer cette version',
      'releasesDownload': 'Télécharger',
      'releasesRetry': 'Réessayer',
      'releasesFailed': 'Impossible de charger la liste. Vérifiez la connexion et réessayez.',
      'releasesGoBackTitle': 'Revenir à la {version}',
      'releasesGoBackSteps': 'Android ne peut pas installer une version plus ancienne par-dessus une plus récente.\n\n1. Gardez votre fichier ou code QR AndVPN : désinstaller efface vos profils.\n2. Touchez Télécharger et attendez la fin.\n3. Désinstallez AndVPN.\n4. Ouvrez le fichier téléchargé pour l’installer, puis ajoutez de nouveau votre profil.',
      'appName': 'AndVPN',
      'tagline': 'Un client. Tous les protocoles.',
      'navHome': 'Connexion',
      'navConfigs': 'Profils',
      'navServers': 'Serveurs',
      'navSettings': 'Réglages',
      'homeTitle': 'Connexion',
      'homeHint':
          'Importez un profil, puis connectez. Les moteurs tournent sur l’appareil.',
      'homeConnect': 'Connecter',
      'homeDisconnect': 'Déconnecter',
      'homeConnecting': 'Connexion…',
      'homeConnected': 'Connecté',
      'homeConnectedNoDefaultRoute':
          'V2Ray est connecté, mais le trafic Internet ne le traverse pas. Activez « Forcer la route par défaut » dans les réglages du tunnel.',
      'homeReady': 'Prêt à connecter',
      'homeNoProfile': 'Aucun profil — importez-en un dans Profils.',
      'homeImportHint':
          'Ajoutez un profil avec + ou le bouton QR pour vous connecter.',
      'homeSessionOk': 'Connecté',
      'homeSessionFail': 'Échec de connexion',
      'homeVpnPermissionDenied':
          'Permission VPN refusée — acceptez la boîte système.',
      'homeHeartbeatOn': 'Heartbeat actif',
      'homeTraffic': 'Données',
      'homeTrafficStub': 'Compteurs visibles quand le tunnel les rapporte.',
      'homeTrafficDetailsNote':
          'Les totaux du jour et des paquets apparaissent si le tunnel les fournit.',
      'homeTrafficLive': 'En direct du tunnel',
      'homeDownload': 'Téléchargement',
      'homeUpload': 'Envoi',
      'homePickProfile': 'Choisir un profil',
      'homeDuration': 'Session {duration}',
      'connectProtocol': 'Connexion',
      'connectServer': 'Serveur',
      'connectDnsChip': 'DNS',
      'connectRoutingChip': 'Routage',
      'connectDuration': 'Durée',
      'connectReceived': 'Reçu',
      'connectSent': 'Envoyé',
      'connectSession': 'Cette connexion',
      'connectToday': 'Aujourd’hui',
      'connectPackets': 'Paquets',
      'connectPrivacy': 'Politique de confidentialité',
      'connectSwitchToV2Ray': 'Passer à V2Ray et connecter',
      'homeProtected': 'Votre trafic passe par AndVPN.',
      'homeTapToConnect': 'Touchez Connecter pour commencer.',
      'homeConnectingHint': 'Cela peut prendre jusqu’à une minute.',
      'connectCancelled': 'Connexion annulée',
      'errorNoHandshake':
          'Le serveur n’a pas répondu. Essayez V2Ray ou les données mobiles. Si cela persiste, contactez l’assistance.',
      'errorTimedOut':
          'Pas de réponse à temps. Essayez un autre protocole ou réseau.',
      'errorNotSupported':
          'Ce téléphone ne prend pas en charge ce type de connexion. Choisissez-en un autre.',
      'protocolUnsupported': 'Non pris en charge sur ce téléphone',
      'protocolAuto': 'Automatique',
      'protocolAutoShort': 'Auto',
      'protocolAutoHint': 'Essaie le type suivant quand l’un ne répond pas',
      'connectSwitched':
          'Connecté avec {name}. Ce réseau a bloqué votre premier choix.',
      'homeConnectedWith': 'Connecté avec {name}',
      'homeConnectingWith': 'Connexion avec {name}',
      'usageToday': 'Aujourd’hui',
      'usageWeek': '7 derniers jours',
      'usageMonth': '30 derniers jours',
      'usageAll': 'Depuis le début',
      'usageEmpty': 'Aucune donnée utilisée sur cette période.',
      'connectNoAnswer': 'Aucune réponse sur ce réseau',
      'connectTryingAnotherWay':
          'Ce réseau répond lentement. Essai d’une autre méthode…',
      'connectAllBlocked':
          'Connexion impossible sur ce réseau. Essayez les données mobiles ou un autre Wi-Fi.',
      'protocolChoose': 'Type de connexion',
      'protocolConfigured': 'Configuré sur ce profil',
      'protocolPlanned': 'Absent de ce profil',
      'serversTitle': 'Emplacements',
      'serversSubtitle': 'Choisissez par où passe votre connexion.',
      'serversNeedProfile':
          'Importez et sélectionnez un profil pour voir ses serveurs.',
      'serversEmpty': 'Aucun serveur — importez un profil.',
      'serversPrimaryPlaceholder': 'Serveur principal',
      'serversFallbackNotice':
          'La liste n’a pas pu être chargée. Voici le serveur principal.',
      'serversApiOnlyNotice': 'Ajoutez un profil pour choisir un serveur.',
      'serversLoadError': 'Impossible de charger les emplacements',
      'serversRefresh': 'Actualiser les emplacements',
      'serversCurrent': 'Actuel',
      'serversLoad': 'Charge',
      'configsSubtitle':
          'Les profils sont enregistrés sur cet appareil uniquement.',
      'subscriptionTitle': 'Abonnement',
      'subscriptionEmpty': 'Aucun profil',
      'subscriptionImportCta': 'Importer',
      'configsSwitchTitle': 'Changer de profil ?',
      'configsSwitchBody':
          'AndVPN est connecté. Passer à « {name} » déconnectera d’abord le tunnel.',
      'configsSwitchConfirm': 'Déconnecter et changer',
      'configsRenameBlocked':
          'Déconnectez ou changez de profil avant de renommer celui qui est connecté.',
      'subscriptionNoExpiry': 'Sans expiration',
      'subscriptionExpired': 'Expiré',
      'subscriptionExpiredOn': 'Expiré le {date}',
      'subscriptionExpiresToday': 'Expire aujourd’hui',
      'subscriptionExpiresOn': 'Expire le {date}',
      'subscriptionDayLeft': '1 jour restant',
      'subscriptionDaysLeft': '{n} jours restants',
      'settingsHubHint':
          'Ouvrez une catégorie. Chaque page a un seul rôle — connexion, DNS, routage ou infos.',
      'settingsNetworkGroup': 'Réseau',
      'settingsAppGroup': 'Application',
      'settingsNavTunnelHint': 'Kill switch et trafic dans le tunnel.',
      'settingsNavDnsHint': 'Résolveurs, FakeDNS et options DNS.',
      'settingsNavRoutingHint': 'Stratégie de domaine, règles et geo.',
      'settingsNavSubscriptionHint': 'Mises à jour et annonces.',
      'settingsNavSpeedTestHint': 'Comment la vitesse est mesurée.',
      'settingsNavAdvancedHint': 'Partage proxy et à la demande.',
      'settingsNavAboutHint':
          'Version, privilèges, confidentialité et backends.',
      'settingsDnsOptions': 'Options DNS',
      'settingsDnsServers': 'Serveurs DNS',
      'settingsAddDnsServer': 'Ajouter un serveur DNS',
      'settingsDnsAddress': 'Adresse',
      'settingsDnsTransport': 'Transport',
      'settingsDnsServersHint':
          'Enregistrés sur cet appareil. Les serveurs DNS personnalisés ne sont pas encore reliés aux moteurs.',
      'settingsDnsOptionsHint': 'Journaux moteur et repli.',
      'settingsDnsLog': 'Journal DNS',
      'settingsDnsLogHint':
          'Marquer les requêtes DNS dans les logs si supporté.',
      'settingsDnsDisableCache': 'Désactiver le cache',
      'settingsDnsDisableCacheHint': 'Ignorer le cache DNS.',
      'settingsDnsDisableFallback': 'Désactiver le repli',
      'settingsDnsDisableFallbackHint': 'Ne pas basculer vers d’autres DNS.',
      'settingsDnsDisableFallbackIfMatch': 'Pas de repli si correspondance',
      'settingsDnsDisableFallbackIfMatchHint':
          'Ignorer le repli si une règle de domaine a déjà matché.',
      'settingsGeoAssets': 'Ressources geo',
      'settingsGeoAssetsHint':
          'Importer ou télécharger geosite.dat et geoip.dat dans le stockage privé. '
              'Les moteurs mobiles ne consomment pas encore ces fichiers.',
      'settingsGeoSource': 'Dépôt GitHub geosite',
      'settingsGeoSourceHint': 'owner/repository ; utilisé pour geosite.dat',
      'settingsGeoUrl': 'URL d’import',
      'settingsGeoUrlHint':
          'URL HTTPS se terminant par geoip.dat, geosite.dat ou dlc.dat',
      'settingsGeoAssetMissing': 'Non téléchargé',
      'settingsGeoAssetStored': 'Stocké localement : {name} ({size})',
      'settingsGeoAssetProgress':
          'Téléchargement de {name} : {received} / {total}',
      'settingsGeoAssetsDownloaded': '{assets} stockés localement.',
      'settingsGeoAssetError': 'Échec de l’opération Geo : {error}',
      'settingsGeoImportUrl': 'Importer depuis une URL',
      'settingsGeoImportFile': 'Importer depuis un fichier',
      'settingsGeoDownload': 'Télécharger',
      'settingsAboutBody':
          'AndVPN est développé par EKD Digital, une société logicielle fondée sur la foi qui crée une technologie éthique au service des entreprises, des communautés et des personnes.',
      'settingsCompanyWebsite': 'Visiter le site',
      'settingsPrivileges': 'Privilèges',
      'settingsPrivilegesBodyMobile':
          'Android demande une fois la permission VPN. iOS exige un entitlement Network Extension pour un Packet Tunnel réel.',
      'settingsHelper': 'AndVPN Helper',
      'settingsHelperUnavailable': 'Indisponible',
      'settingsHelperUnavailableMobile':
          'Le helper bureau n’est pas utilisé sur mobile — la permission VPN système suffit.',
      'settingsPrivacyHint': 'Comment AndVPN traite vos données.',
      'settingsProtocolsHint':
          'WireGuard et OpenVPN utilisent des moteurs Android intégrés. V2Ray nécessite un moteur ajouté ; les autres protocoles ne sont pas encore implémentés.',
      'configsTitle': 'Profils',
      'configsEmpty':
          'Aucun profil. Ouvrez votre fichier AndVPN, scannez son code QR ou collez son lien.',
      'configsPingAll': 'Ping tout',
      'configsPingStub': 'Le ping est un placeholder jusqu’à la sonde native.',
      'configsPingDone':
          '{ok} sur {n} ont répondu. Les types UDP ne peuvent pas être testés.',
      'configsRemoveCopies': 'Supprimer {n} copies',
      'configsRemoveCopiesBody':
          'Un exemplaire de chaque profil est conservé, avec son nom.',
      'configsSort': 'Trier',
      'configsSortName': 'Nom',
      'configsSortNameAsc': 'Nom A–Z',
      'configsSortNameDesc': 'Nom Z–A',
      'configsSortProtocol': 'Protocole',
      'configsSortRecent': 'Récent',
      'configsSortPing': 'Ping',
      'configsImport': 'Importer',
      'configsImportHint':
          'Collez du JSON .andvpn, URI andvpn:// ou lien (vmess/vless/…). Scannez un QR ailleurs, puis collez.',
      'configsImportAction': 'Importer',
      'configsImportOk': 'Profil importé',
      'configsImportFail': 'Échec import',
      'configsImportFailed': 'Échec import',
      'configsImportClipboard': 'Coller le presse-papiers',
      'configsImportClipboardEmpty': 'Presse-papiers vide',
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
      'shareCopyProtocolConfig': 'Copier la config {protocol}',
      'shareCopied': 'Copié',
      'shareQr': 'QR code',
      'shareQrLater': 'QR code',
      'shareQrHint': 'Scannez pour importer sur un autre appareil.',
      'shareQrDeferred': 'QR différé — garde l’app légère.',
      'shareQrCrowded': 'URI trop long ; le QR serait illisible.',
      'shareExportFile': 'Exporter le fichier .andvpn',
      'shareExported': 'Partagé / exporté.',
      'shareExportFailed': 'Impossible d’exporter le fichier.',
      'importTitle': 'Ajouter un profil',
      'importHint':
          'Choisissez une méthode d’importation. Chaque import est enregistré séparément, sans remplacer les autres.',
      'importFileTitle': 'Importer / Ouvrir .andvpn',
      'importFileSub':
          '.andvpn, WireGuard .conf ou OpenVPN .ovpn — ou Ouvrir avec AndVPN depuis Fichiers',
      'importScanTitle': 'Scanner un code QR',
      'importScanSub': 'Utiliser votre caméra',
      'importImageTitle': 'Importer une image QR',
      'importImageSub': 'Image PNG / JPG du code QR — aucune caméra nécessaire',
      'importOr': 'ou coller',
      'importPasteLabel': 'Coller une configuration ou un lien andvpn://',
      'importPastePlaceholder': 'andvpn://… ou { … } ou [Interface] / [Peer] …',
      'importApply': 'Importer la config collée',
      'qrHint':
          'Pointez votre caméra vers le code QR du tableau de bord AndVPN.',
      'qrCameraUnavailable':
          'Caméra indisponible. Vérifiez son autorisation ou réessayez.',
      'qrRetry': 'Réessayer la caméra',
      'qrAllowCamera': 'Autoriser l’accès à la caméra',
      'qrOpenSettings': 'Ouvrir les paramètres de l’application',
      'qrSettingsUnavailable':
          'Impossible d’ouvrir les paramètres de l’application.',
      'qrPermissionStillDenied':
          'L’accès à la caméra est toujours refusé. Réessayez ou ouvrez les réglages.',
      'qrPermissionRequestFailed':
          'Impossible de demander l’accès à la caméra.',
      'qrChooseImage': 'Utiliser une image QR',
      'qrClose': 'Fermer',
      'qrNotFound': 'Aucun code QR trouvé dans cette image.',
      'qrBadImage': 'Impossible de lire ce fichier image.',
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
          'Fait passer le trafic Internet par le VPN. Désactivez uniquement pour un routage fractionné volontaire.',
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
      'settingsRoutingRules': 'Règles',
      'settingsRoutingRulesEmpty': 'Aucune règle personnalisée',
      'settingsRoutingRulesCount': '{count} règles',
      'settingsRuleAdd': 'Ajouter une règle',
      'settingsRuleEdit': 'Modifier la règle',
      'settingsRuleName': 'Nom',
      'settingsRuleAction': 'Action',
      'settingsRuleDomains': 'Domaines',
      'settingsRuleIps': 'IP / CIDR',
      'settingsRuleGeosite': 'Geosite',
      'settingsRuleGeoip': 'GeoIP',
      'settingsRulePort': 'Port',
      'settingsRuleProtocol': 'Protocole',
      'settingsRuleNetwork': 'Réseau',
      'settingsRoutingNote':
          'Les critères sont enregistrés sur cet appareil. Le support natif du tunnel est incomplet ; les actions geo enregistrent seulement une intention.',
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
      'updateNow': 'Mettre à jour',
      'updateMarqueeTap': 'Télécharger et installer la mise à jour',
      'updateChecking': 'Recherche de mises à jour…',
      'updateUpToDate': 'Vous utilisez la dernière version.',
      'updateAvailable': 'Mise à jour disponible : v{version}.',
      'updateFailed': 'Échec de la recherche de mise à jour.',
      'updateMarqueeAvailable':
          'AndVPN {version} est disponible — touchez pour mettre à jour',
      'updateDownloading': 'Téléchargement de la mise à jour…',
      'updateDownloadingProgress':
          'Téléchargement de la mise à jour : {progress} %',
      'updateInstallPermission':
          'Autorisez AndVPN à installer des applications dans les paramètres, puis touchez à nouveau la mise à jour.',
      'updateInstallerOpened':
          'Confirmez la mise à jour dans l’installateur Android.',
      'updateInstallFailed':
          'Impossible d’installer la mise à jour. Vérifiez la connexion et réessayez.',
      'languageSystem': 'Système',
      'languageHint': 'La langue de cette application.',
      'appearanceSystem': 'Système',
      'appearanceLight': 'Clair',
      'appearanceDark': 'Sombre',
      'appearanceHint': 'Clair, sombre ou comme votre appareil.',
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
  String get navServers => _t('navServers');
  String get navSettings => _t('navSettings');
  String get homeTitle => _t('homeTitle');
  String get homeHint => _t('homeHint');
  String get homeConnect => _t('homeConnect');
  String get homeDisconnect => _t('homeDisconnect');
  String get homeConnecting => _t('homeConnecting');
  String get homeConnected => _t('homeConnected');
  String get homeConnectedNoDefaultRoute => _t('homeConnectedNoDefaultRoute');
  String get homeReady => _t('homeReady');
  String get homeNoProfile => _t('homeNoProfile');
  String get homeImportHint => _t('homeImportHint');
  String get homeSessionOk => _t('homeSessionOk');
  String get homeSessionFail => _t('homeSessionFail');
  String get homeVpnPermissionDenied => _t('homeVpnPermissionDenied');
  String get homeHeartbeatOn => _t('homeHeartbeatOn');
  String get homeTraffic => _t('homeTraffic');
  String get homeTrafficStub => _t('homeTrafficStub');
  String get homeTrafficDetailsNote => _t('homeTrafficDetailsNote');
  String get homeTrafficLive => _t('homeTrafficLive');
  String get homeDownload => _t('homeDownload');
  String get homeUpload => _t('homeUpload');
  String get homePickProfile => _t('homePickProfile');
  String homeDuration(String duration) =>
      _t('homeDuration').replaceAll('{duration}', duration);
  String get connectProtocol => _t('connectProtocol');
  String get connectServer => _t('connectServer');
  String get connectDnsChip => _t('connectDnsChip');
  String get connectRoutingChip => _t('connectRoutingChip');
  String get connectDuration => _t('connectDuration');
  String get connectReceived => _t('connectReceived');
  String get connectSent => _t('connectSent');
  String get connectSession => _t('connectSession');
  String get connectToday => _t('connectToday');
  String get connectPackets => _t('connectPackets');
  String get connectPrivacy => _t('connectPrivacy');
  String get connectSwitchToV2Ray => _t('connectSwitchToV2Ray');
  String get homeProtected => _t('homeProtected');
  String get homeTapToConnect => _t('homeTapToConnect');
  String get homeConnectingHint => _t('homeConnectingHint');
  String get connectCancelled => _t('connectCancelled');
  String get errorNoHandshake => _t('errorNoHandshake');
  String get errorTimedOut => _t('errorTimedOut');
  String get errorNotSupported => _t('errorNotSupported');
  String get protocolUnsupported => _t('protocolUnsupported');
  String get protocolAuto => _t('protocolAuto');
  String get protocolAutoShort => _t('protocolAutoShort');
  String get protocolAutoHint => _t('protocolAutoHint');
  String get connectSwitched => _t('connectSwitched');
  String get homeConnectedWith => _t('homeConnectedWith');
  String get homeConnectingWith => _t('homeConnectingWith');
  String get usageToday => _t('usageToday');
  String get usageWeek => _t('usageWeek');
  String get usageMonth => _t('usageMonth');
  String get usageAll => _t('usageAll');
  String get usageEmpty => _t('usageEmpty');
  String get connectNoAnswer => _t('connectNoAnswer');
  String get connectTryingAnotherWay => _t('connectTryingAnotherWay');
  String get connectAllBlocked => _t('connectAllBlocked');
  String get protocolChoose => _t('protocolChoose');
  String get protocolConfigured => _t('protocolConfigured');
  String get protocolNotYet => _t('protocolNotYet');
  String get protocolNotYetHint => _t('protocolNotYetHint');
  String get protocolPlanned => _t('protocolPlanned');
  String get serversTitle => _t('serversTitle');
  String get serversSubtitle => _t('serversSubtitle');
  String get serversNeedProfile => _t('serversNeedProfile');
  String get serversEmpty => _t('serversEmpty');
  String get serversPrimaryPlaceholder => _t('serversPrimaryPlaceholder');
  String get serversFallbackNotice => _t('serversFallbackNotice');
  String get serversApiOnlyNotice => _t('serversApiOnlyNotice');
  String get serversLoadError => _t('serversLoadError');
  String get serversRefresh => _t('serversRefresh');
  String get serversCurrent => _t('serversCurrent');
  String get serversLoad => _t('serversLoad');
  String get configsSubtitle => _t('configsSubtitle');
  String get subscriptionTitle => _t('subscriptionTitle');
  String get subscriptionEmpty => _t('subscriptionEmpty');
  String get subscriptionImportCta => _t('subscriptionImportCta');
  String get configsSwitchTitle => _t('configsSwitchTitle');
  String configsSwitchBody(String name) =>
      _t('configsSwitchBody').replaceAll('{name}', name);
  String get configsSwitchConfirm => _t('configsSwitchConfirm');
  String get configsRenameBlocked => _t('configsRenameBlocked');
  String expiryString(String key, {Map<String, String>? params}) {
    var s = _t(key);
    params?.forEach((k, v) => s = s.replaceAll('{$k}', v));
    return s;
  }

  String get settingsHubHint => _t('settingsHubHint');
  String get settingsNetworkGroup => _t('settingsNetworkGroup');
  String get settingsAppGroup => _t('settingsAppGroup');
  String get settingsNavTunnelHint => _t('settingsNavTunnelHint');
  String get settingsNavDnsHint => _t('settingsNavDnsHint');
  String get settingsNavRoutingHint => _t('settingsNavRoutingHint');
  String get settingsNavSubscriptionHint => _t('settingsNavSubscriptionHint');
  String get settingsNavSpeedTestHint => _t('settingsNavSpeedTestHint');
  String get settingsNavAdvancedHint => _t('settingsNavAdvancedHint');
  String get settingsNavAboutHint => _t('settingsNavAboutHint');
  String get settingsDnsOptions => _t('settingsDnsOptions');
  String get settingsDnsServers => _t('settingsDnsServers');
  String get settingsAddDnsServer => _t('settingsAddDnsServer');
  String get settingsDnsAddress => _t('settingsDnsAddress');
  String get settingsDnsTransport => _t('settingsDnsTransport');
  String get settingsDnsServersHint => _t('settingsDnsServersHint');
  String get settingsDnsOptionsHint => _t('settingsDnsOptionsHint');
  String get settingsDnsLog => _t('settingsDnsLog');
  String get settingsDnsLogHint => _t('settingsDnsLogHint');
  String get settingsDnsDisableCache => _t('settingsDnsDisableCache');
  String get settingsDnsDisableCacheHint => _t('settingsDnsDisableCacheHint');
  String get settingsDnsDisableFallback => _t('settingsDnsDisableFallback');
  String get settingsDnsDisableFallbackHint =>
      _t('settingsDnsDisableFallbackHint');
  String get settingsDnsDisableFallbackIfMatch =>
      _t('settingsDnsDisableFallbackIfMatch');
  String get settingsDnsDisableFallbackIfMatchHint =>
      _t('settingsDnsDisableFallbackIfMatchHint');
  String get settingsGeoAssets => _t('settingsGeoAssets');
  String get settingsGeoAssetsHint => _t('settingsGeoAssetsHint');
  String get settingsGeoSource => _t('settingsGeoSource');
  String get settingsGeoSourceHint => _t('settingsGeoSourceHint');
  String get settingsGeoUrl => _t('settingsGeoUrl');
  String get settingsGeoUrlHint => _t('settingsGeoUrlHint');
  String get settingsGeoAssetMissing => _t('settingsGeoAssetMissing');
  String settingsGeoAssetStored(String name, String size) =>
      _t('settingsGeoAssetStored')
          .replaceAll('{name}', name)
          .replaceAll('{size}', size);
  String settingsGeoAssetProgress(String name, String received, String total) =>
      _t('settingsGeoAssetProgress')
          .replaceAll('{name}', name)
          .replaceAll('{received}', received)
          .replaceAll('{total}', total);
  String settingsGeoAssetsDownloaded(String assets) =>
      _t('settingsGeoAssetsDownloaded').replaceAll('{assets}', assets);
  String settingsGeoAssetError(String error) =>
      _t('settingsGeoAssetError').replaceAll('{error}', error);
  String get settingsGeoImportUrl => _t('settingsGeoImportUrl');
  String get settingsGeoImportFile => _t('settingsGeoImportFile');
  String get settingsGeoDownload => _t('settingsGeoDownload');
  String get settingsAboutBody => _t('settingsAboutBody');
  String get settingsCompanyWebsite => _t('settingsCompanyWebsite');
  String get settingsPrivileges => _t('settingsPrivileges');
  String get settingsPrivilegesBodyMobile => _t('settingsPrivilegesBodyMobile');
  String get settingsHelper => _t('settingsHelper');
  String get settingsHelperUnavailable => _t('settingsHelperUnavailable');
  String get settingsHelperUnavailableMobile =>
      _t('settingsHelperUnavailableMobile');
  String get settingsPrivacyHint => _t('settingsPrivacyHint');
  String get settingsProtocolsHint => _t('settingsProtocolsHint');
  String get configsTitle => _t('configsTitle');
  String get configsEmpty => _t('configsEmpty');
  String get configsPingAll => _t('configsPingAll');
  String get configsPingStub => _t('configsPingStub');
  String configsPingResult(int ok, int n) =>
      _t('configsPingDone').replaceAll('{ok}', '$ok').replaceAll('{n}', '$n');
  String configsRemoveCopies(int n) =>
      _t('configsRemoveCopies').replaceAll('{n}', '$n');
  String get configsRemoveCopiesBody => _t('configsRemoveCopiesBody');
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
  String get configsImportClipboard => _t('configsImportClipboard');
  String get configsImportClipboardEmpty => _t('configsImportClipboardEmpty');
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
  String shareCopyProtocolConfig(String protocol) =>
      _t('shareCopyProtocolConfig').replaceAll('{protocol}', protocol);
  String get shareCopied => _t('shareCopied');
  String get shareQr => _t('shareQr');
  String get shareQrLater => _t('shareQrLater');
  String get shareQrHint => _t('shareQrHint');
  String get shareQrDeferred => _t('shareQrDeferred');
  String get shareQrCrowded => _t('shareQrCrowded');
  String get shareExportFile => _t('shareExportFile');
  String get shareExported => _t('shareExported');
  String get shareExportFailed => _t('shareExportFailed');
  String get importTitle => _t('importTitle');
  String get importHint => _t('importHint');
  String get importFileTitle => _t('importFileTitle');
  String get importFileSub => _t('importFileSub');
  String get importScanTitle => _t('importScanTitle');
  String get importScanSub => _t('importScanSub');
  String get importImageTitle => _t('importImageTitle');
  String get importImageSub => _t('importImageSub');
  String get importOr => _t('importOr');
  String get importPasteLabel => _t('importPasteLabel');
  String get importPastePlaceholder => _t('importPastePlaceholder');
  String get importApply => _t('importApply');
  String get qrHint => _t('qrHint');
  String get qrCameraUnavailable => _t('qrCameraUnavailable');
  String get qrRetry => _t('qrRetry');
  String get qrAllowCamera => _t('qrAllowCamera');
  String get qrOpenSettings => _t('qrOpenSettings');
  String get qrSettingsUnavailable => _t('qrSettingsUnavailable');
  String get qrPermissionStillDenied => _t('qrPermissionStillDenied');
  String get qrPermissionRequestFailed => _t('qrPermissionRequestFailed');
  String get qrChooseImage => _t('qrChooseImage');
  String get qrClose => _t('qrClose');
  String get qrNotFound => _t('qrNotFound');
  String get qrBadImage => _t('qrBadImage');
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
  String get releasesTitle => _t('releasesTitle');
  String get importConfirmTitle => _t('importConfirmTitle');
  String get importConfirmServer => _t('importConfirmServer');
  String get importConfirmTrust => _t('importConfirmTrust');
  String get importConfirmAdd => _t('importConfirmAdd');
  String importConfirmReplaces(String name) =>
      _t('importConfirmReplaces').replaceAll('{name}', name);
  String get updatesAutomatic => _t('updatesAutomatic');
  String get updatesAutomaticHint => _t('updatesAutomaticHint');
  String get releasesOpenPage => _t('releasesOpenPage');
  String get releasesHint => _t('releasesHint');
  String get releasesInstalled => _t('releasesInstalled');
  String get releasesInstallThis => _t('releasesInstallThis');
  String get releasesDownload => _t('releasesDownload');
  String get releasesRetry => _t('releasesRetry');
  String get releasesFailed => _t('releasesFailed');
  String get releasesGoBackSteps => _t('releasesGoBackSteps');
  String releasesGoBackTitle(String version) =>
      _t('releasesGoBackTitle').replaceAll('{version}', version);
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
  String get settingsRoutingRules => _t('settingsRoutingRules');
  String get settingsRoutingRulesEmpty => _t('settingsRoutingRulesEmpty');
  String settingsRoutingRulesCount(int count) =>
      _t('settingsRoutingRulesCount').replaceAll('{count}', '$count');
  String get settingsRuleAdd => _t('settingsRuleAdd');
  String get settingsRuleEdit => _t('settingsRuleEdit');
  String get settingsRuleName => _t('settingsRuleName');
  String get settingsRuleAction => _t('settingsRuleAction');
  String get settingsRuleDomains => _t('settingsRuleDomains');
  String get settingsRuleIps => _t('settingsRuleIps');
  String get settingsRuleGeosite => _t('settingsRuleGeosite');
  String get settingsRuleGeoip => _t('settingsRuleGeoip');
  String get settingsRulePort => _t('settingsRulePort');
  String get settingsRuleProtocol => _t('settingsRuleProtocol');
  String get settingsRuleNetwork => _t('settingsRuleNetwork');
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
  String get updateNow => _t('updateNow');
  String get updateMarqueeTap => _t('updateMarqueeTap');
  String get updateChecking => _t('updateChecking');
  String get updateUpToDate => _t('updateUpToDate');
  String get updateFailed => _t('updateFailed');
  String updateAvailable(String version) =>
      _t('updateAvailable').replaceAll('{version}', version);
  String updateMarqueeAvailable(String version) =>
      _t('updateMarqueeAvailable').replaceAll('{version}', version);
  String updateDownloading(double? progress) {
    if (progress == null) return _t('updateDownloading');
    final percent = (progress * 100).round().toString();
    return _t('updateDownloadingProgress').replaceAll('{progress}', percent);
  }

  String get updateInstallPermission => _t('updateInstallPermission');
  String get updateInstallerOpened => _t('updateInstallerOpened');
  String get updateInstallFailed => _t('updateInstallFailed');
  String get languageSystem => _t('languageSystem');
  String get languageHint => _t('languageHint');
  String get appearanceSystem => _t('appearanceSystem');
  String get appearanceLight => _t('appearanceLight');
  String get appearanceDark => _t('appearanceDark');
  String get appearanceHint => _t('appearanceHint');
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
