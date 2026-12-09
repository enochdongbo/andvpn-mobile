import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/andvpn_models.dart';

String _flagEmoji(String flag) {
  final code = flag.trim().toLowerCase();
  if (code.length != 2) return '🌐';
  final a = code.codeUnitAt(0);
  final b = code.codeUnitAt(1);
  if (a < 97 || a > 122 || b < 97 || b > 122) return '🌐';
  return String.fromCharCodes([0x1F1E6 + (a - 97), 0x1F1E6 + (b - 97)]);
}

Future<String?> showServerPickerSheet(
  BuildContext context, {
  required List<AndVpnServerInfo> servers,
  String? selectedId,
}) {
  final t = AppLocalizations.of(context);

  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t.connectServer,
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 8),
              if (servers.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    t.serversEmpty,
                    textAlign: TextAlign.center,
                    style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                        ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(ctx).height * 0.5,
                  ),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: servers.length,
                    itemBuilder: (_, i) {
                      final s = servers[i];
                      final selected =
                          (selectedId != null && s.id == selectedId) ||
                              (selectedId == null && s.isCurrent);
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Text(
                          _flagEmoji(s.flag),
                          style: const TextStyle(fontSize: 22),
                        ),
                        title: Text(s.name),
                        subtitle: Text(
                          [
                            if (s.location.isNotEmpty) s.location,
                            if (s.protocols.isNotEmpty) s.protocols.join(', '),
                          ].join(' · '),
                        ),
                        trailing: selected
                            ? Icon(
                                Icons.check,
                                color: Theme.of(ctx).colorScheme.primary,
                              )
                            : null,
                        onTap: () => Navigator.pop(ctx, s.id),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
