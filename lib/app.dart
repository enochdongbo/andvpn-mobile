import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'api/andvpn_api_client.dart';
import 'features/configs/configs_page.dart';
import 'features/home/home_page.dart';
import 'features/settings/settings_page.dart';
import 'l10n/app_localizations.dart';
import 'services/profile_store.dart';
import 'theme/andvpn_theme.dart';
import 'vpn/vpn_service.dart';

class AndVpnApp extends StatefulWidget {
  const AndVpnApp({
    super.key,
    this.vpn,
    this.api,
    this.store,
  });

  final VpnService? vpn;
  final AndVpnApiClient? api;
  final ProfileStore? store;

  @override
  State<AndVpnApp> createState() => _AndVpnAppState();
}

class _AndVpnAppState extends State<AndVpnApp> {
  late final VpnService _vpn = widget.vpn ?? VpnService();
  late final AndVpnApiClient _api = widget.api ?? AndVpnApiClient();
  late final ProfileStore _store = widget.store ?? ProfileStore();

  int _index = 0;
  Locale? _localeOverride;
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    // Fire-and-forget lean disk hydrate (no path_provider dep).
    _store.loadFromDisk();
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AndVPN',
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
            HomePage(vpn: _vpn, store: _store, api: _api),
            ConfigsPage(store: _store, api: _api),
            SettingsPage(
              localeOverride: _localeOverride,
              onLocaleChanged: (locale) =>
                  setState(() => _localeOverride = locale),
              themeMode: _themeMode,
              onThemeModeChanged: (mode) =>
                  setState(() => _themeMode = mode),
            ),
          ];
          return Scaffold(
            body: IndexedStack(index: _index, children: pages),
            bottomNavigationBar: NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.home_outlined),
                  selectedIcon: const Icon(Icons.home),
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
      ),
    );
  }
}
