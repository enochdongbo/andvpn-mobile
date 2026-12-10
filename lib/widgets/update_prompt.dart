import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

class UpdatePrompt extends StatelessWidget {
  const UpdatePrompt({
    super.key,
    required this.version,
    required this.onUpdate,
    required this.onLater,
  });

  final String version;
  final VoidCallback onUpdate;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final t = AppLocalizations.of(context);

    return Row(
      children: [
        Icon(
          Icons.system_update_alt_outlined,
          color: colors.primary,
          size: 18,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            t.updateAvailable(version),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurface,
            ),
          ),
        ),
        TextButton(
          onPressed: onLater,
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          child: Text(t.updateLater),
        ),
        const SizedBox(width: 4),
        FilledButton(
          onPressed: onUpdate,
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          child: Text(t.updateNow),
        ),
      ],
    );
  }
}
