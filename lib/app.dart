import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'api/andvpn_api_client.dart';
import 'features/configs/configs_page.dart';
import 'features/home/home_page.dart';
import 'features/settings/settings_page.dart';
import 'l10n/app_localizations.dart';
import 'services/network_settings.dart';
import 'services/profile_store.dart';
import 'services/update_checker.dart';
import 'theme/andvpn_theme.dart';
import 'vpn/vpn_service.dart';
import 'widgets/update_marquee.dart';

class AndVpnApp extends StatefulWidget {
  const AndVpnApp({
    super.key,
    this.vpn,
    this.api,
    this.store,
    this.updates,
    this.networkSettings,
  });

  final VpnService? vpn;
  final AndVpnApiClient? api;
  final ProfileStore? store;
  final UpdateChecker? updates;
  final NetworkSettingsStore? networkSettings;

  @override
  State<AndVpnApp> createState() => _AndVpnAppState();
}

class _AndVpnAppState extends State<AndVpnApp> {
  late final VpnService _vpn = widget.vpn ?? VpnService();
  late final AndVpnApiClient _api = widget.api ?? AndVpnApiClient();
  late final ProfileStore _store = widget.store ?? ProfileStore();
  late final UpdateChecker _updates = widget.updates ?? UpdateChecker();
  late final NetworkSettingsStore _network =
      widget.networkSettings ?? NetworkSettingsStore();
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  int _index = 0;
  Locale? _localeOverride;
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _store.loadFromDisk();
    _network.load();
    _updates.scheduleStartupCheck();
  }

  @override
  void dispose() {
    _updates.dispose();
    _api.close();
    super.dispose();
  }

  Future<void> _onMarqueeOpen() async {
    final url = _updates.openUrl;
    final ok = await _vpn.platform.openExternal(url);
    if (!ok) {
      _messengerKey.currentState?.showSnackBar(
        SnackBar(content: Text(url)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AndVPN',
      scaffoldMessengerKey: _messengerKey,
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
          final pages = [
            HomePage(
              vpn: _vpn,
              store: _store,
              api: _api,
              networkSettings: _network,
              onOpenProfiles: () => setState(() => _index = 1),
            ),
            ConfigsPage(store: _store, api: _api),
            SettingsPage(
              localeOverride: _localeOverride,
              onLocaleChanged: (locale) =>
                  setState(() => _localeOverride = locale),
              themeMode: _themeMode,
              onThemeModeChanged: (mode) => setState(() => _themeMode = mode),
              updates: _updates,
              vpn: _vpn,
              networkSettings: _network,
            ),
          ];
          return AnimatedBuilder(
            animation: _updates,
            builder: (context, _) {
              return Scaffold(
                body: Column(
                  children: [
                    SafeArea(
                      bottom: false,
                      child: UpdateMarquee(
                        visible: _updates.marqueeVisible,
                        version: _updates.remoteVersion,
                        onOpen: _onMarqueeOpen,
                        onDismiss: _updates.dismiss,
                      ),
                    ),
                    Expanded(
                      child: IndexedStack(index: _index, children: pages),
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
