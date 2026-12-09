import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/andvpn_models.dart';
import '../../services/profile_store.dart';

/// Servers tab — desktop ServersView parity (from active profile).
class ServersPage extends StatelessWidget {
  const ServersPage({super.key, required this.store});

  final ProfileStore store;

  String _flagEmoji(String flag) {
    final code = flag.trim().toLowerCase();
    if (code.length != 2) return '🌐';
    final a = code.codeUnitAt(0);
    final b = code.codeUnitAt(1);
    if (a < 97 || a > 122 || b < 97 || b > 122) return '🌐';
    return String.fromCharCodes([0x1F1E6 + (a - 97), 0x1F1E6 + (b - 97)]);
  }

  String _loadLabel(int load) {
    if (load <= 0) return '—';
    if (load < 40) return 'Low';
    if (load < 75) return 'Med';
    return 'High';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final active = store.active;
        final servers = active?.servers ?? const <AndVpnServerInfo>[];
        return Scaffold(
          appBar: AppBar(title: Text(t.serversTitle)),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Text(
                  t.serversSubtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Expanded(
                child: active == null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            t.serversNeedProfile,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      )
                    : servers.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                t.serversEmpty,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            itemCount: servers.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final s = servers[index];
                              return ListTile(
                                selected: s.isCurrent,
                                leading: Text(
                                  _flagEmoji(s.flag),
                                  style: const TextStyle(fontSize: 22),
                                ),
                                title: Text(
                                  s.isCurrent
                                      ? '${s.name} · ${t.serversCurrent}'
                                      : s.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  [
                                    if (s.location.isNotEmpty) s.location,
                                    if (s.protocols.isNotEmpty)
                                      s.protocols.join(', '),
                                  ].join(' · '),
                                ),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      t.serversLoad,
                                      style: theme.textTheme.labelSmall,
                                    ),
                                    Text(
                                      _loadLabel(s.load),
                                      style:
                                          theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                onTap: () =>
                                    store.selectServer(active.deviceId, s.id),
                              );
                            },
                          ),
              ),
            ],
          ),
        );
      },
    );
  }
}
