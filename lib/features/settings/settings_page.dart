import 'package:flutter/material.dart';

import '../../config/api_config.dart';
import '../../config/app_version.dart';
import '../../l10n/app_localizations.dart';
import '../../services/network_settings.dart';
import '../../services/update_checker.dart';
import '../../vpn/vpn_service.dart';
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
    required this.vpn,
    required this.networkSettings,
  });

  final Locale? localeOverride;
  final ValueChanged<Locale?> onLocaleChanged;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final UpdateChecker updates;
  final VpnService vpn;
  final NetworkSettingsStore networkSettings;

  Future<void> _checkUpdates(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(SnackBar(content: Text(t.updateChecking)));
    final phase = await updates.check(userInitiated: true);
    if (!context.mounted) return;
    final String msg;
    switch (phase) {
      case UpdatePhase.available:
        msg = t.updateAvailable(updates.remoteVersion);
      case UpdatePhase.upToDate:
        msg = t.updateUpToDate;
      case UpdatePhase.error:
        msg = '${t.updateFailed} ${updates.lastError ?? ''}'.trim();
      case UpdatePhase.checking:
      case UpdatePhase.idle:
        msg = t.updateChecking;
    }
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(msg)));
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
              t.settingsAbout,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ListTile(
            title: Text(t.settingsApi),
            subtitle: Text(ApiConfig.apiBaseUrl),
            dense: true,
          ),
          ListTile(
            title: Text(t.settingsVersion),
            subtitle: Text('AndVPN Mobile v${AppVersion.current}'),
            dense: true,
          ),
          ListTile(
            title: Text(t.settingsProtocols),
            subtitle: const Text('V2RAY · OPENVPN · WIREGUARD* · others*'),
            dense: true,
          ),
          AnimatedBuilder(
            animation: updates,
            builder: (context, _) {
              final subtitle = updates.phase == UpdatePhase.available
                  ? t.updateAvailable(updates.remoteVersion)
                  : t.settingsCheckUpdates;
              return ListTile(
                leading: const Icon(Icons.system_update_alt_outlined),
                title: Text(t.settingsCheckUpdates),
                subtitle: Text(subtitle),
                trailing: updates.phase == UpdatePhase.checking
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
                onTap: updates.phase == UpdatePhase.checking
                    ? null
                    : () => _checkUpdates(context),
              );
            },
          ),
          const Divider(height: 1),
          _hub(
            context,
            Icons.lan_outlined,
            t.settingsTunnel,
            () => openTunnelSettings(context, networkSettings),
          ),
          _hub(
            context,
            Icons.dns_outlined,
            t.settingsDns,
            () => openDnsSettings(context, networkSettings),
          ),
          _hub(
            context,
            Icons.alt_route_outlined,
            t.settingsRouting,
            () => openRoutingSettings(context, networkSettings),
          ),
          _hub(
            context,
            Icons.card_membership_outlined,
            t.settingsSubscription,
            () => openSubscriptionSettings(context, networkSettings),
          ),
          _hub(
            context,
            Icons.speed_outlined,
            t.settingsSpeedTest,
            () => openSpeedTestSettings(context, networkSettings),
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
            () => openAdvancedSettings(context, networkSettings),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(t.settingsPrivacy),
            subtitle: Text(ApiConfig.privacyUrl),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final ok = await vpn.platform.openExternal(ApiConfig.privacyUrl);
              if (!context.mounted) return;
              if (!ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(ApiConfig.privacyUrl)),
                );
              }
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
    VoidCallback onTap,
  ) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
