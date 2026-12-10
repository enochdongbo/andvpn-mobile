import 'package:flutter/material.dart';

import '../../api/andvpn_api_client.dart';
import '../../l10n/app_localizations.dart';
import '../../models/andvpn_models.dart';
import '../../services/profile_store.dart';

/// Servers tab — profile choices plus the public catalog when available.
class ServersPage extends StatefulWidget {
  const ServersPage({
    super.key,
    required this.store,
    required this.api,
    required this.visible,
  });

  final ProfileStore store;
  final AndVpnApiClient api;
  final bool visible;

  @override
  State<ServersPage> createState() => _ServersPageState();
}

class _ServersPageState extends State<ServersPage> {
  Future<List<AndVpnServerInfo>>? _catalogFuture;

  @override
  void initState() {
    super.initState();
    if (widget.visible) _loadCatalog();
  }

  @override
  void didUpdateWidget(covariant ServersPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible &&
        (!oldWidget.visible || oldWidget.api != widget.api)) {
      _loadCatalog();
    }
  }

  void _loadCatalog() {
    _catalogFuture = widget.api.listServers();
  }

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

  AndVpnServerInfo _primaryPlaceholder(AppLocalizations t) {
    return AndVpnServerInfo(
      id: 'primary-host-placeholder',
      name: t.serversPrimaryPlaceholder,
      location: 'vs.andgroupco.com',
      region: 'global',
      flag: 'sg',
      endpoint: 'vs.andgroupco.com',
      load: 0,
      protocols: const [
        'WIREGUARD',
        'OPENVPN',
        'V2RAY',
        'IPSEC',
        'SOFTETHER',
        'OPENCONNECT',
      ],
      isCurrent: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final active = widget.store.active;
        final profileServers = active?.servers ?? const <AndVpnServerInfo>[];
        return Scaffold(
          appBar: AppBar(
            title: Text(t.serversTitle),
            actions: [
              IconButton(
                tooltip: t.serversRefresh,
                onPressed: () => setState(_loadCatalog),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: FutureBuilder<List<AndVpnServerInfo>>(
            future: _catalogFuture,
            builder: (context, snapshot) {
              final hasProfileServers = profileServers.isNotEmpty;
              final catalogServers = snapshot.data ?? const [];
              final hasCatalogServers = catalogServers.isNotEmpty;
              final showingPlaceholder =
                  !hasProfileServers && !hasCatalogServers;
              final servers = hasProfileServers
                  ? profileServers
                  : hasCatalogServers
                      ? catalogServers
                      : [_primaryPlaceholder(t)];

              return Column(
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
                  if (!hasProfileServers &&
                      snapshot.connectionState == ConnectionState.waiting)
                    const LinearProgressIndicator(minHeight: 2),
                  if (!hasProfileServers && snapshot.hasError)
                    _ServerNotice(
                      message: '${t.serversLoadError}: ${snapshot.error}',
                      icon: Icons.error_outline,
                      color: theme.colorScheme.error,
                    ),
                  if (!hasProfileServers && hasCatalogServers)
                    _ServerNotice(
                      message: t.serversApiOnlyNotice,
                      icon: Icons.info_outline,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  if (!hasProfileServers && showingPlaceholder)
                    _ServerNotice(
                      message: t.serversFallbackNotice,
                      icon: Icons.info_outline,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: servers.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final server = servers[index];
                        final selectable =
                            hasProfileServers && active != null;
                        final details = <String>[
                          if (server.location.isNotEmpty &&
                              server.location != server.endpoint)
                            server.location,
                          if (server.endpoint?.isNotEmpty == true)
                            server.endpoint!,
                          if (server.protocols.isNotEmpty)
                            server.protocols.join(', '),
                        ];
                        return ListTile(
                          selected: server.isCurrent,
                          leading: Text(
                            _flagEmoji(server.flag),
                            style: const TextStyle(fontSize: 22),
                          ),
                          title: Text(
                            server.isCurrent
                                ? '${server.name} · ${t.serversCurrent}'
                                : server.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(details.join(' · ')),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                t.serversLoad,
                                style: theme.textTheme.labelSmall,
                              ),
                              Text(
                                _loadLabel(server.load),
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          onTap: selectable
                              ? () => widget.store
                                  .selectServer(active.deviceId, server.id)
                              : null,
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _ServerNotice extends StatelessWidget {
  const _ServerNotice({
    required this.message,
    required this.icon,
    required this.color,
  });

  final String message;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: color,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
