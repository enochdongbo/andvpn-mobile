import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../config/api_config.dart';
import '../../config/app_version.dart';
import '../../l10n/app_localizations.dart';
import '../../services/update_checker.dart';
import '../../vpn/vpn_service.dart';
import '../../widgets/update_prompt.dart';
import 'releases_page.dart';

/// About — desktop Settings → About parity (company, privileges stub, updates).
class AboutPage extends StatelessWidget {
  const AboutPage({
    super.key,
    required this.updates,
    required this.onInstallUpdate,
    required this.vpn,
  });

  final UpdateChecker updates;
  final Future<void> Function() onInstallUpdate;
  final VpnService vpn;

  Future<void> _checkUpdates(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final theme = Theme.of(context);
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
        msg = t.updateFailed;
      case UpdatePhase.checking:
      case UpdatePhase.idle:
        msg = t.updateChecking;
    }
    messenger.hideCurrentSnackBar();
    if (phase == UpdatePhase.available) {
      messenger.showSnackBar(
        SnackBar(
          content: UpdatePrompt(
            version: updates.remoteVersion,
            onUpdate: () {
              messenger.hideCurrentSnackBar();
              onInstallUpdate();
            },
            onLater: () {
              updates.dismiss();
              messenger.hideCurrentSnackBar();
            },
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: theme.colorScheme.surface,
          duration: const Duration(seconds: 12),
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: theme.colorScheme.outline.withValues(alpha: 0.35),
            ),
          ),
        ),
      );
      return;
    }
    messenger.showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _open(BuildContext context, String url) async {
    final ok = await vpn.platform.openExternal(url);
    if (!context.mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(url)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(t.settingsAbout)),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              t.settingsAboutBody,
              style: theme.textTheme.bodyMedium,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.language_outlined),
            title: Text(t.settingsCompanyWebsite),
            subtitle: const Text('ekddigital.com'),
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: () => _open(context, 'https://ekddigital.com'),
          ),
          const Divider(height: 1),
          ListTile(
            title: Text(t.settingsPrivileges),
            subtitle: Text(t.settingsPrivilegesBodyMobile),
          ),
          ListTile(
            title: Text(t.settingsHelper),
            subtitle: Text(t.settingsHelperUnavailableMobile),
            trailing: Text(
              t.settingsHelperUnavailable,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            title: Text(t.settingsApi),
            subtitle: const Text(ApiConfig.apiBaseUrl),
          ),
          ListTile(
            title: Text(t.settingsVersion),
            subtitle: const Text('AndVPN Mobile v${AppVersion.current}'),
          ),
          ListTile(
            title: Text(t.settingsProtocols),
            subtitle: Text(t.settingsProtocolsHint),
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
          if (defaultTargetPlatform == TargetPlatform.android)
            ValueListenableBuilder<bool>(
              valueListenable: updates.automatic,
              builder: (context, on, _) => SwitchListTile(
                secondary: const Icon(Icons.autorenew),
                title: Text(t.updatesAutomatic),
                subtitle: Text(t.updatesAutomaticHint),
                value: on,
                onChanged: (value) => updates.automatic.value = value,
              ),
            ),
          ListTile(
            leading: const Icon(Icons.history),
            title: Text(t.releasesTitle),
            subtitle: Text(t.releasesHint),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ReleasesPage(
                  openUrl: vpn.platform.openExternal,
                  onInstallLatest: onInstallUpdate,
                ),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(t.settingsPrivacy),
            subtitle: Text(t.settingsPrivacyHint),
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: () => _open(context, ApiConfig.privacyUrl),
          ),
        ],
      ),
    );
  }
}
