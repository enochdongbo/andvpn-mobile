import 'package:flutter/material.dart';

import '../../api/andvpn_api_client.dart';
import '../../l10n/app_localizations.dart';
import '../../services/profile_store.dart';
import 'share_sheet.dart';

/// Profiles list — compact rows, TCP ping, sort, rename, share (desktop IA).
class ConfigsPage extends StatelessWidget {
  const ConfigsPage({
    super.key,
    required this.store,
    required this.api,
  });

  final ProfileStore store;
  final AndVpnApiClient api;

  Future<void> _importPaste(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final controller = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.configsImport),
        content: TextField(
          controller: controller,
          maxLines: 8,
          decoration: InputDecoration(
            hintText: t.configsImportHint,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: Text(t.configsImportAction),
          ),
        ],
      ),
    );
    if (raw == null || raw.trim().isEmpty || !context.mounted) return;

    try {
      final cfg = await api.importRaw(raw);
      await store.upsert(cfg);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.configsImportOk)),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${t.configsImportFail}: $e')),
      );
    }
  }

  Future<void> _rename(BuildContext context, String id, String current) async {
    final t = AppLocalizations.of(context);
    final controller = TextEditingController(text: current);
    final next = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.configsRename),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: t.configsRenameHint,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: Text(t.actionSave),
          ),
        ],
      ),
    );
    if (next == null || next.trim().isEmpty) return;
    await store.rename(id, next);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final profiles = store.profiles;
        return Scaffold(
          appBar: AppBar(
            title: Text(t.configsTitle),
            actions: [
              PopupMenuButton<ProfileSort>(
                tooltip: t.configsSort,
                icon: const Icon(Icons.sort),
                onSelected: store.setSort,
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: ProfileSort.nameAsc,
                    child: Text(t.configsSortNameAsc),
                  ),
                  PopupMenuItem(
                    value: ProfileSort.nameDesc,
                    child: Text(t.configsSortNameDesc),
                  ),
                  PopupMenuItem(
                    value: ProfileSort.protocol,
                    child: Text(t.configsSortProtocol),
                  ),
                  PopupMenuItem(
                    value: ProfileSort.recent,
                    child: Text(t.configsSortRecent),
                  ),
                  PopupMenuItem(
                    value: ProfileSort.ping,
                    child: Text(t.configsSortPing),
                  ),
                ],
              ),
              TextButton(
                onPressed: () async {
                  await store.pingAll();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(t.configsPingDone)),
                  );
                },
                child: Text(t.configsPingAll),
              ),
            ],
          ),
          body: profiles.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      t.configsEmpty,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              : ListView.separated(
                  itemCount: profiles.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final p = profiles[index];
                    final active = store.activeId == p.deviceId;
                    final ping = store.pingMs[p.deviceId];
                    final proto =
                        p.preferredProtocol?.protocol ?? p.activeProtocol;
                    return ListTile(
                      dense: true,
                      selected: active,
                      leading: Icon(
                        active
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: active ? theme.colorScheme.primary : null,
                        size: 20,
                      ),
                      title: Text(
                        p.displayLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        [
                          if (proto.isNotEmpty) proto,
                          if (p.ipAddress.isNotEmpty) p.ipAddress,
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            ping == null ? '—' : '${ping}ms',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          PopupMenuButton<String>(
                            icon: const Icon(Icons.more_vert, size: 20),
                            onSelected: (action) async {
                              switch (action) {
                                case 'rename':
                                  await _rename(
                                    context,
                                    p.deviceId,
                                    p.displayLabel,
                                  );
                                case 'share':
                                  await showProfileShareSheet(context, p);
                                case 'remove':
                                  final remove = await showDialog<bool>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: Text(t.configsRemove),
                                      content: Text(p.displayLabel),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(ctx, false),
                                          child: Text(t.cancel),
                                        ),
                                        FilledButton(
                                          onPressed: () =>
                                              Navigator.pop(ctx, true),
                                          child: Text(t.configsRemove),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (remove == true) {
                                    await store.remove(p.deviceId);
                                  }
                              }
                            },
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: 'rename',
                                child: Text(t.configsRename),
                              ),
                              PopupMenuItem(
                                value: 'share',
                                child: Text(t.shareTitle),
                              ),
                              PopupMenuItem(
                                value: 'remove',
                                child: Text(t.configsRemove),
                              ),
                            ],
                          ),
                        ],
                      ),
                      onTap: () => store.select(p.deviceId),
                      onLongPress: () =>
                          _rename(context, p.deviceId, p.displayLabel),
                    );
                  },
                ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _importPaste(context),
            tooltip: t.configsImport,
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }
}
