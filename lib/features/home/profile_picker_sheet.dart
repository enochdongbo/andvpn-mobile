import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../services/profile_store.dart';

Future<String?> showProfilePickerSheet(
  BuildContext context, {
  required ProfileStore store,
}) {
  final t = AppLocalizations.of(context);
  final activeId = store.activeId;

  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (ctx) {
      final profiles = store.profiles;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t.homePickProfile,
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 8),
              if (profiles.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    t.homeNoProfile,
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
                    itemCount: profiles.length,
                    itemBuilder: (_, i) {
                      final p = profiles[i];
                      final selected = p.deviceId == activeId;
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(p.displayLabel),
                        subtitle: Text(p.activeProtocol),
                        trailing: selected
                            ? Icon(
                                Icons.check,
                                color: Theme.of(ctx).colorScheme.primary,
                              )
                            : null,
                        onTap: () => Navigator.pop(ctx, p.deviceId),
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
