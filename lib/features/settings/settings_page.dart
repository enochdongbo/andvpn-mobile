import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../services/network_settings.dart';
import '../../services/update_checker.dart';
import '../../vpn/vpn_service.dart';
import 'about_page.dart';
import 'appearance_page.dart';
import 'language_page.dart';
import 'network_settings_pages.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.localeOverride,
    required this.onLocaleChanged,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.updates,
    required this.onInstallUpdate,
    required this.vpn,
    required this.networkSettings,
  });

  final Locale? localeOverride;
  final ValueChanged<Locale?> onLocaleChanged;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final UpdateChecker updates;
  final Future<void> Function() onInstallUpdate;
  final VpnService vpn;
  final NetworkSettingsStore networkSettings;

  Widget _sectionLabel(BuildContext context, String label) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        label,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(t.settingsTitle)),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              t.settingsHubHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          _sectionLabel(context, t.settingsNetworkGroup),
          _hub(
            context,
            Icons.lan_outlined,
            t.settingsTunnel,
            t.settingsNavTunnelHint,
            () => openTunnelSettings(context, networkSettings),
          ),
          _hub(
            context,
            Icons.dns_outlined,
            t.settingsDns,
            t.settingsNavDnsHint,
            () => openDnsSettings(context, networkSettings),
          ),
          _hub(
            context,
            Icons.alt_route_outlined,
            t.settingsRouting,
            t.settingsNavRoutingHint,
            () => openRoutingSettings(context, networkSettings),
          ),
          _hub(
            context,
            Icons.card_membership_outlined,
            t.settingsSubscription,
            t.settingsNavSubscriptionHint,
            () => openSubscriptionSettings(context, networkSettings),
          ),
          _hub(
            context,
            Icons.speed_outlined,
            t.settingsSpeedTest,
            t.settingsNavSpeedTestHint,
            () => openSpeedTestSettings(context, networkSettings),
          ),
          _hub(
            context,
            Icons.tune_outlined,
            t.settingsAdvanced,
            t.settingsNavAdvancedHint,
            () => openAdvancedSettings(context, networkSettings),
          ),
          _sectionLabel(context, t.settingsAppGroup),
          ListTile(
            leading: const Icon(Icons.translate_outlined),
            title: Text(t.settingsLanguage),
            subtitle: Text(t.languageHint),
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
            subtitle: Text(t.appearanceHint),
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
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(t.settingsAbout),
            subtitle: Text(t.settingsNavAboutHint),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AboutPage(
                    updates: updates,
                    onInstallUpdate: onInstallUpdate,
                    vpn: vpn,
                  ),
                ),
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
    String label,
    String hint,
    VoidCallback onTap,
  ) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(hint),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
