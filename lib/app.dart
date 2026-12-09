import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'features/configs/configs_page.dart';
import 'features/home/home_page.dart';
import 'features/settings/settings_page.dart';
import 'l10n/app_localizations.dart';
import 'theme/andvpn_theme.dart';
import 'vpn/vpn_service.dart';

class AndVpnApp extends StatefulWidget {
  const AndVpnApp({super.key, VpnService? vpn});

  final VpnService? vpn;

  @override
  State<AndVpnApp> createState() => _AndVpnAppState();
}

class _AndVpnAppState extends State<AndVpnApp> {
  late final VpnService _vpn = widget.vpn ?? VpnService();
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AndVPN',
      debugShowCheckedModeBanner: false,
      theme: AndVpnTheme.light(),
      localeResolutionCallback: (device, supported) {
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
            HomePage(vpn: _vpn),
            const ConfigsPage(),
            const SettingsPage(),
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
