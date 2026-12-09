import 'package:flutter/material.dart';

import '../../config/api_config.dart';
import '../../l10n/app_localizations.dart';
import 'appearance_page.dart';
import 'language_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.localeOverride,
    required this.onLocaleChanged,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final Locale? localeOverride;
  final ValueChanged<Locale?> onLocaleChanged;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(t.settingsTitle)),
      body: ListView(
        children: [
          ListTile(
            title: Text(t.settingsApi),
            subtitle: Text(ApiConfig.apiBaseUrl),
            dense: true,
          ),
          const Divider(height: 1),
          _hub(
            context,
            Icons.lan_outlined,
            t.settingsTunnel,
            stub: true,
          ),
          _hub(context, Icons.dns_outlined, t.settingsDns, stub: true),
          _hub(
            context,
            Icons.alt_route_outlined,
            t.settingsRouting,
            stub: true,
          ),
          _hub(
            context,
            Icons.card_membership_outlined,
            t.settingsSubscription,
            stub: true,
          ),
          ListTile(
            leading: const Icon(Icons.translate_outlined),
            title: Text(t.settingsLanguage),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => LanguagePage(
                    selected: localeOverride,
                    onChanged: onLocaleChanged,
                  ),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: Text(t.settingsAppearance),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AppearancePage(
                    mode: themeMode,
                    onChanged: onThemeModeChanged,
                  ),
                ),
              );
            },
          ),
          _hub(
            context,
            Icons.tune_outlined,
            t.settingsAdvanced,
            stub: true,
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(t.settingsPrivacy),
            subtitle: Text(ApiConfig.privacyUrl),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('${t.settingsPrivacy} — URL ready')),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _hub(
    BuildContext context,
    IconData icon,
    String label, {
    bool stub = false,
  }) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right),
      onTap: stub
          ? () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('$label — TODO')),
              );
            }
          : null,
    );
  }
}
