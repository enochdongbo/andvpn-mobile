import 'package:flutter/material.dart';

import '../../api/andvpn_api_client.dart';
import '../../l10n/app_localizations.dart';
import '../../models/andvpn_models.dart';
import '../../services/endpoint_ping.dart';
import '../../services/expiry.dart';
import '../../services/host_mask.dart';
import '../../services/profile_names.dart';
import '../../services/profile_store.dart';
import '../../services/vpn_fallback.dart';
import 'add_profile_sheet.dart';
import 'share_sheet.dart';

/// Profiles list — desktop ProfilesView chrome (toolbar, rows, guards).
class ConfigsPage extends StatelessWidget {
  const ConfigsPage({
    super.key,
    required this.store,
    required this.api,
  });

  final ProfileStore store;
  final AndVpnApiClient api;

  Future<void> _openAdd(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final cfg = await showAddProfileSheet(context, store: store, api: api);
    if (cfg == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t.configsImported(cfg.displayLabel))),
    );
  }

  Future<void> _rename(BuildContext context, String id, String current) async {
    final t = AppLocalizations.of(context);
    if (store.tunnelUp && store.activeId == id) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.configsRenameBlocked)),
      );
      return;
    }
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
    if (next == null || next.trim().isEmpty || !context.mounted) return;
    await store.rename(id, next);
  }

  Future<void> _selectProfile(
      BuildContext context, String id, String name) async {
    final t = AppLocalizations.of(context);
    if (store.activeId == id) return;
    if (store.tunnelUp && store.activeId != null) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(t.configsSwitchTitle),
          content: Text(t.configsSwitchBody(name)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t.configsSwitchConfirm),
            ),
          ],
        ),
      );
      if (ok != true || !context.mounted) return;
      await store.onForceDisconnect?.call();
      store.setTunnelUp(false);
    }
    await store.select(id);
  }

  Future<void> _removeCopies(BuildContext context, int copies) async {
    final t = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.configsRemoveCopies(copies)),
        content: Text(t.configsRemoveCopiesBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(t.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t.configsRemove),
          ),
        ],
      ),
    );
    if (ok == true) await store.removeDuplicates();
  }

  String _hostLine(AndVpnProtocolEntry? preferred, String ip) {
    final endpoint = preferred?.endpoint;
    final port = preferred?.port ?? 0;
    if (endpoint != null && endpoint.trim().isNotEmpty) {
      final parts = splitHostPort(endpoint);
      final host = maskHost(parts.host);
      final shown = port > 0 ? port : parts.port;
      if (shown != null) return '$host:$shown';
      return host;
    }
    if (ip.isNotEmpty) return maskHost(ip);
    return '';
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
              IconButton(
                tooltip: t.importScanTitle,
                onPressed: () => _openAdd(context),
                icon: const Icon(Icons.qr_code_scanner),
              ),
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
                  final result = await store.pingAll();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        t.configsPingResult(result.answered, result.asked),
                      ),
                    ),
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
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          t.configsSubtitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          t.configsEmpty,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 360),
                          child: FilledButton.icon(
                            onPressed: () => _openAdd(context),
                            icon: const Icon(Icons.add),
                            label: Text(t.importTitle),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  // Room to scroll the last row out from under the add button.
                  padding: const EdgeInsets.only(bottom: 96),
                  itemCount: profiles.length + 1,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      final copies = store.duplicates.length;
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.configsSubtitle,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            if (copies > 0)
                              TextButton.icon(
                                onPressed: () => _removeCopies(context, copies),
                                icon: const Icon(Icons.copy_all_outlined),
                                label: Text(t.configsRemoveCopies(copies)),
                              ),
                          ],
                        ),
                      );
                    }
                    final p = profiles[index - 1];
                    final active = store.activeId == p.deviceId;
                    final ping = store.pingMs[p.deviceId];
                    final proto =
                        p.preferredProtocol?.protocol ?? p.activeProtocol;
                    final host = _hostLine(p.preferredProtocol, p.ipAddress);
                    final expiry = formatExpiry(
                      describeExpiry(p.expiresAt),
                      t: (key, {params}) => t.expiryString(key, params: params),
                      localeTag: localeTagFor(
                        Localizations.localeOf(context).languageCode,
                      ),
                    );
                    return ListTile(
                      dense: true,
                      selected: active,
                      leading: _TypeTag(typeTag(p), active: active),
                      title: Text(
                        p.displayLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            [
                              if (proto.isNotEmpty) protocolName(proto),
                              if (host.isNotEmpty) host,
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            expiry.headline,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            ping != null
                                ? '${ping}ms'
                                : ProfileStore.isUdpOnly(p)
                                    ? 'UDP'
                                    : '—',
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
                      onTap: () =>
                          _selectProfile(context, p.deviceId, p.displayLabel),
                      onLongPress: () =>
                          _rename(context, p.deviceId, p.displayLabel),
                    );
                  },
                ),
          floatingActionButton: FloatingActionButton(
            heroTag: 'add-profile',
            onPressed: () => _openAdd(context),
            tooltip: t.importTitle,
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }
}

/// The side tag that says what a profile is, as on desktop.
class _TypeTag extends StatelessWidget {
  const _TypeTag(this.tag, {required this.active});

  final String tag;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label: tag,
      selected: active,
      excludeSemantics: true,
      child: Container(
        width: 26,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.primary.withValues(alpha: active ? 1 : 0.18),
          borderRadius: BorderRadius.circular(6),
        ),
        child: RotatedBox(
          quarterTurns: 3,
          child: Text(
            tag,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: active ? colors.onPrimary : colors.primary,
            ),
          ),
        ),
      ),
    );
  }
}
