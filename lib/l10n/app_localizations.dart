import 'package:flutter/widgets.dart';

import 'languages.dart';
import 'strings/en.dart';

/// The app's text. To add a language, see `languages.dart`.
class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static final supportedLocales = [
    for (final language in appLanguages) Locale(language.code),
  ];

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  String _t(String key) {
    final strings = languageFor(locale.languageCode).strings;
    return strings[key] ?? englishStrings[key] ?? key;
  }

  String get appName => _t('appName');
  String get dataNoticeTitle => _t('dataNoticeTitle');
  String get dataNoticeCollected => _t('dataNoticeCollected');
  String get dataNoticeUse => _t('dataNoticeUse');
  String get dataNoticeAccept => _t('dataNoticeAccept');
  String get navHome => _t('navHome');
  String get navConfigs => _t('navConfigs');
  String get navServers => _t('navServers');
  String get navSettings => _t('navSettings');
  String get homeConnect => _t('homeConnect');
  String get homeDisconnect => _t('homeDisconnect');
  String get homeConnectedNoDefaultRoute => _t('homeConnectedNoDefaultRoute');
  String get homeReady => _t('homeReady');
  String get homeNoProfile => _t('homeNoProfile');
  String get homeImportHint => _t('homeImportHint');
  String get homeSessionOk => _t('homeSessionOk');
  String get homeSessionFail => _t('homeSessionFail');
  String get vpnSimulator => _t('vpnSimulator');
  String get vpnAllowIos => _t('vpnAllowIos');
  String get vpnAllowAndroid => _t('vpnAllowAndroid');
  String get vpnSetupFailed => _t('vpnSetupFailed');
  String get homeTraffic => _t('homeTraffic');
  String get homePickProfile => _t('homePickProfile');
  String get connectProtocol => _t('connectProtocol');
  String get connectServer => _t('connectServer');
  String get connectReceived => _t('connectReceived');
  String get connectSent => _t('connectSent');
  String get connectSession => _t('connectSession');
  String get connectSwitchToV2Ray => _t('connectSwitchToV2Ray');
  String get homeProtected => _t('homeProtected');
  String get homeTapToConnect => _t('homeTapToConnect');
  String get homeConnectingHint => _t('homeConnectingHint');
  String get connectCancelled => _t('connectCancelled');
  String get errorNoHandshake => _t('errorNoHandshake');
  String errorGeneric(String detail) =>
      _t('errorGeneric').replaceAll('{detail}', detail);
  String get errorTimedOut => _t('errorTimedOut');
  String get errorNotSupported => _t('errorNotSupported');
  String get protocolUnsupported => _t('protocolUnsupported');
  String get protocolAuto => _t('protocolAuto');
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
  String get settingsPrivacyHint => _t('settingsPrivacyHint');
  String get settingsProtocolsHint => _t('settingsProtocolsHint');
  String get configsTitle => _t('configsTitle');
  String get configsEmpty => _t('configsEmpty');
  String get configsPingAll => _t('configsPingAll');
  String configsPingResult(int ok, int n) =>
      _t('configsPingDone').replaceAll('{ok}', '$ok').replaceAll('{n}', '$n');
  String configsRemoveCopies(int n) =>
      _t('configsRemoveCopies').replaceAll('{n}', '$n');
  String get configsRemoveCopiesBody => _t('configsRemoveCopiesBody');
  String get configsSort => _t('configsSort');
  String get configsSortNameAsc => _t('configsSortNameAsc');
  String get configsSortNameDesc => _t('configsSortNameDesc');
  String get configsSortProtocol => _t('configsSortProtocol');
  String get configsSortRecent => _t('configsSortRecent');
  String get configsSortPing => _t('configsSortPing');
  String get configsImportOk => _t('configsImportOk');
  String get configsImportFail => _t('configsImportFail');
  String get configsImportClipboard => _t('configsImportClipboard');
  String get configsImportClipboardEmpty => _t('configsImportClipboardEmpty');
  String configsImported(String name) => '${_t('configsImportOk')}: $name';
  String get configsRemove => _t('configsRemove');
  String get configsRename => _t('configsRename');
  String get configsRenameHint => _t('configsRenameHint');
  String get actionSave => _t('actionSave');
  String get cancel => _t('cancel');
  String get shareTitle => _t('shareTitle');
  String get shareCopyUri => _t('shareCopyUri');
  String get shareCopyJson => _t('shareCopyJson');
  String shareCopyProtocolConfig(String protocol) =>
      _t('shareCopyProtocolConfig').replaceAll('{protocol}', protocol);
  String get shareCopied => _t('shareCopied');
  String get shareQr => _t('shareQr');
  String get shareQrHint => _t('shareQrHint');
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
      appLanguages.any((language) => language.code == locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale);

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) =>
      false;
}
