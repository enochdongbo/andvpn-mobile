import 'package:flutter/material.dart';

import '../../config/api_config.dart';
import '../../l10n/app_localizations.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    final hubs = <_HubItem>[
      _HubItem(Icons.lan_outlined, t.settingsTunnel),
      _HubItem(Icons.dns_outlined, t.settingsDns),
      _HubItem(Icons.alt_route_outlined, t.settingsRouting),
      _HubItem(Icons.card_membership_outlined, t.settingsSubscription),
      _HubItem(Icons.translate_outlined, t.settingsLanguage),
      _HubItem(Icons.palette_outlined, t.settingsAppearance),
      _HubItem(Icons.tune_outlined, t.settingsAdvanced),
      _HubItem(Icons.privacy_tip_outlined, t.settingsPrivacy),
    ];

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
          ...hubs.map(
            (h) => ListTile(
              leading: Icon(h.icon),
              title: Text(h.label),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${h.label} — TODO')),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _HubItem {
  const _HubItem(this.icon, this.label);
  final IconData icon;
  final String label;
}
