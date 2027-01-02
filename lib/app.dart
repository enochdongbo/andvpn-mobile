import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'api/andvpn_api_client.dart';
import 'config/api_config.dart';
import 'config/app_version.dart';
import 'features/configs/add_profile_sheet.dart';
import 'features/configs/confirm_import.dart';
import 'features/configs/configs_page.dart';
import 'features/configs/qr_scan_page.dart';
import 'features/home/home_page.dart';
import 'features/servers/servers_page.dart';
import 'features/settings/settings_page.dart';
import 'l10n/app_localizations.dart';
import 'models/andvpn_models.dart';
import 'services/app_prefs.dart';
import 'services/data_notice.dart';
import 'services/usage_history.dart';
import 'services/incoming_import.dart';
import 'services/network_settings.dart';
import 'services/profile_import.dart';
import 'services/profile_store.dart';
import 'services/auto_update.dart';
import 'services/update_checker.dart';
import 'services/update_installer.dart';
import 'services/update_platform.dart';
import 'theme/andvpn_theme.dart';
import 'vpn/vpn_service.dart';
import 'widgets/data_notice.dart';
import 'widgets/update_marquee.dart';

class AndVpnApp extends StatefulWidget {
  const AndVpnApp({
    super.key,
    this.vpn,
    this.api,
    this.store,
    this.updates,
    this.updateInstaller,
    this.networkSettings,
    this.askDataNotice = false,
  });

  /// Shows the data notice until it has been accepted.
  final bool askDataNotice;

  final VpnService? vpn;
  final AndVpnApiClient? api;
  final ProfileStore? store;
  final UpdateChecker? updates;
  final UpdateInstaller? updateInstaller;
  final NetworkSettingsStore? networkSettings;

  @override
  State<AndVpnApp> createState() => _AndVpnAppState();
}

class _AndVpnAppState extends State<AndVpnApp> with WidgetsBindingObserver {
  late final VpnService _vpn = widget.vpn ?? VpnService();
  late final AndVpnApiClient _api = widget.api ?? AndVpnApiClient();
  late final ProfileStore _store = widget.store ?? ProfileStore();
  late final UpdateChecker _updates = widget.updates ?? UpdateChecker();
  late final UpdateInstaller _updateInstaller =
      widget.updateInstaller ??
      UpdateInstaller(platform: MethodChannelUpdatePlatform());
  late final Listenable _updateState = Listenable.merge([
    _updates,
    _updateInstaller,
  ]);
  late final NetworkSettingsStore _network =
      widget.networkSettings ?? NetworkSettingsStore();
  final UsageHistory _usage = UsageHistory();
  late final IncomingImportService _incoming = IncomingImportService(
    api: _api,
    store: _store,
  );
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();
  final _navigatorKey = GlobalKey<NavigatorState>();

  Future<bool> _confirmIncoming(AndVpnConfig cfg) async {
    // A link can arrive before the first screen exists.
    if (_navigatorKey.currentContext == null) {
      await WidgetsBinding.instance.endOfFrame;
    }
    final context = _navigatorKey.currentContext;
    if (context == null || !context.mounted) return false;
    final same = _store.profiles.where((p) => p.deviceId == cfg.deviceId);
    return confirmImport(context, cfg, replaces: same.firstOrNull);
  }

  int _index = 0;
  Locale? _localeOverride;
  ThemeMode _themeMode = ThemeMode.system;
  late final AppPrefs _prefs = AppPrefs(_vpn.platform.getDataDir);

  Future<void> _loadPrefs() async {
    final saved = await _prefs.load();
    if (!mounted) return;
    setState(() {
      _localeOverride = saved.locale;
      _themeMode = saved.theme;
    });
  }

  void _choose({Locale? locale, required ThemeMode theme}) {
    setState(() {
      _localeOverride = locale;
      _themeMode = theme;
    });
    unawaited(_prefs.save(locale, theme));
  }

  Future<void> _showDataNotice() async {
    final notice = DataNoticeStore(_vpn.platform.getDataDir);
    if (await notice.accepted()) return;
    await WidgetsBinding.instance.endOfFrame;
    // The first screen's context, which sits below the app's localizations.
    final context = _navigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    await showDataNotice(
      context,
      onPrivacy: () => _vpn.platform.openExternal(ApiConfig.privacyUrl),
    );
    await notice.accept();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _store.loadFromDisk();
    _loadPrefs();
    _network.load();
    _usage.load();
    // A store build is updated by its store.
    if (!AppVersion.updatedByStore) {
      _updates.scheduleStartupCheck();
    }
    _startAutoUpdate();
    if (widget.askDataNotice) unawaited(_showDataNotice());
    _incoming.onImported = _onImported;
    _incoming.onError = _onImportError;
    _incoming.confirm = _confirmIncoming;
    _incoming.start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _incoming.stop();
    _autoUpdate?.dispose();
    _updates.dispose();
    _updateInstaller.dispose();
    _api.close();
    super.dispose();
  }

  AutoUpdate? _autoUpdate;

  void _startAutoUpdate() {
    if (defaultTargetPlatform != TargetPlatform.android ||
        AppVersion.fromPlayStore ||
        AppVersion.playStoreUrl.trim().isNotEmpty) {
      return;
    }
    final auto = _autoUpdate = AutoUpdate(
      updates: _updates,
      installer: _updateInstaller,
      quiet: MethodChannelUpdatePlatform(),
      dataDir: _vpn.platform.getDataDir,
    );
    unawaited(auto.start());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) _autoUpdate?.appHidden();
    if (state == AppLifecycleState.resumed) _autoUpdate?.appShown();
    if (state == AppLifecycleState.paused) _usage.save();
    if (state == AppLifecycleState.resumed) {
      _incoming.consumePending();
      // A store build is updated by its store.
      if (!AppVersion.updatedByStore) {
        unawaited(_updates.checkIfStale());
      }
    }
  }

  void _onImported(AndVpnConfig cfg) {
    if (!mounted) return;
    setState(() => _index = 1);
    final t = _messengerKey.currentContext != null
        ? AppLocalizations.of(_messengerKey.currentContext!)
        : null;
    _messengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(
          t?.configsImported(cfg.displayLabel) ??
              'Imported ${cfg.displayLabel}',
        ),
      ),
    );
  }

  void _onImportError(Object error) {
    final t = _messengerKey.currentContext != null
        ? AppLocalizations.of(_messengerKey.currentContext!)
        : null;
    _messengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text('${t?.configsImportFail ?? 'Import failed'}: $error'),
      ),
    );
  }

  Future<void> _openAddProfile(BuildContext context) async {
    final cfg = await showAddProfileSheet(context, store: _store, api: _api);
    if (cfg != null) _onImported(cfg);
  }

  Future<void> _openScanQr(BuildContext context) async {
    final raw = await Navigator.of(context)
        .push<String>(MaterialPageRoute(builder: (_) => const QrScanPage()));
    if (raw == null || raw.trim().isEmpty) return;
    try {
      final cfg = await ProfileImporter(_api).importText(raw);
      _onImported(await _store.upsert(cfg));
    } catch (e) {
      _onImportError(e);
    }
  }

  Future<void> _onMarqueeOpen() async {
    if (defaultTargetPlatform == TargetPlatform.android &&
        AppVersion.playStoreUrl.trim().isEmpty) {
      final phase = await _updateInstaller.downloadAndInstall(
        version: _updates.remoteVersion,
        assets: _updates.apkAssets,
      );
      if (!mounted) return;
      final ctx = _messengerKey.currentContext;
      if (ctx == null || !ctx.mounted) return;
      final t = AppLocalizations.of(ctx);
      final message = switch (phase) {
        UpdateInstallPhase.permissionRequired => t.updateInstallPermission,
        UpdateInstallPhase.installerOpened => t.updateInstallerOpened,
        UpdateInstallPhase.error => t.updateInstallFailed,
        UpdateInstallPhase.idle || UpdateInstallPhase.downloading => null,
      };
      if (message != null) {
        _messengerKey.currentState?.showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
      return;
    }

    final url = _updates.openUrl;
    final ok = await _vpn.platform.openExternal(url);
    if (!ok) {
      _messengerKey.currentState?.showSnackBar(SnackBar(content: Text(url)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AndVPN',
      scaffoldMessengerKey: _messengerKey,
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AndVpnTheme.light(),
      darkTheme: AndVpnTheme.dark(),
      themeMode: _themeMode,
      locale: _localeOverride,
      localeResolutionCallback: (device, supported) {
        if (_localeOverride != null) return _localeOverride;
        if (device == null) return supported.first;
        for (final locale in supported) {
          if (locale.languageCode == device.languageCode) return locale;
        }
        return supported.first;
      },
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) {
          final t = AppLocalizations.of(context);
          // Desktop IA: Connect · Profiles · Servers · Settings
          final pages = [
            HomePage(
              vpn: _vpn,
              store: _store,
              api: _api,
              networkSettings: _network,
              usage: _usage,
              onOpenProfiles: () => setState(() => _index = 1),
              onOpenServers: () => setState(() => _index = 2),
              onAddProfile: _openAddProfile,
              onScanQr: _openScanQr,
            ),
            ConfigsPage(store: _store, api: _api),
            ServersPage(store: _store, api: _api, visible: _index == 2),
            SettingsPage(
              localeOverride: _localeOverride,
              onLocaleChanged: (locale) =>
                  _choose(locale: locale, theme: _themeMode),
              themeMode: _themeMode,
              onThemeModeChanged: (mode) =>
                  _choose(locale: _localeOverride, theme: mode),
              updates: _updates,
              onInstallUpdate: _onMarqueeOpen,
              vpn: _vpn,
              networkSettings: _network,
            ),
          ];
          return AnimatedBuilder(
            animation: _updateState,
            builder: (context, _) {
              return Scaffold(
                body: Column(
                  children: [
                    // Only the banner needs the top inset here; without it,
                    // each page handles its own.
                    SafeArea(
                      top: _updates.marqueeVisible,
                      bottom: false,
                      child: UpdateMarquee(
                        visible: _updates.marqueeVisible,
                        version: _updates.remoteVersion,
                        isDownloading:
                            _updateInstaller.phase ==
                            UpdateInstallPhase.downloading,
                        progress: _updateInstaller.progress,
                        onOpen: _onMarqueeOpen,
                        onDismiss: _updates.dismiss,
                      ),
                    ),
                    Expanded(
                      child: MediaQuery.removePadding(
                        context: context,
                        removeTop: _updates.marqueeVisible,
                        child: IndexedStack(index: _index, children: pages),
                      ),
                    ),
                  ],
                ),
                bottomNavigationBar: NavigationBar(
                  selectedIndex: _index,
                  onDestinationSelected: (i) => setState(() => _index = i),
                  destinations: [
                    NavigationDestination(
                      icon: const Icon(Icons.shield_outlined),
                      selectedIcon: const Icon(Icons.shield),
                      label: t.navHome,
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.folder_outlined),
                      selectedIcon: const Icon(Icons.folder),
                      label: t.navConfigs,
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.dns_outlined),
                      selectedIcon: const Icon(Icons.dns),
                      label: t.navServers,
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.settings_outlined),
                      selectedIcon: const Icon(Icons.settings),
                      label: t.navSettings,
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
