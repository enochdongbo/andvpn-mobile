import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/expiry.dart';
import '../theme/andvpn_theme.dart';

/// Connect foot subscription strip — desktop SubscriptionCard parity.
class SubscriptionCard extends StatelessWidget {
  const SubscriptionCard({
    super.key,
    required this.profileName,
    this.expiresAt,
    this.onImport,
    this.onTap,
  });

  final String? profileName;
  final String? expiresAt;
  final VoidCallback? onImport;

  /// Lets the person choose another profile.
  final VoidCallback? onTap;

  Color _toneColor(ExpiryTone tone, ThemeData theme) {
    switch (tone) {
      case ExpiryTone.ok:
        return AndVpnTheme.success;
      case ExpiryTone.warn:
        return const Color(0xFFD97706);
      case ExpiryTone.bad:
        return theme.colorScheme.error;
      case ExpiryTone.muted:
        return theme.colorScheme.onSurfaceVariant;
    }
  }

  // Icons, not text characters: some phones have no font for those.
  IconData _icon(ExpiryInfo info) {
    switch (info.kind) {
      case ExpiryKind.none:
        return Icons.all_inclusive;
      case ExpiryKind.expired:
      case ExpiryKind.today:
        return Icons.priority_high;
      case ExpiryKind.days:
        return info.tone == ExpiryTone.warn
            ? Icons.priority_high
            : Icons.schedule;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final name = profileName;

    if (name == null || name.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.subscriptionEmpty,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    t.subscriptionTitle,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: FilledButton(
                onPressed: onImport,
                child: Text(
                  t.subscriptionImportCta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final info = describeExpiry(expiresAt);
    final text = formatExpiry(
      info,
      t: (key, {params}) => t.expiryString(key, params: params),
      localeTag: localeTagFor(Localizations.localeOf(context).languageCode),
    );
    final tone = _toneColor(info.tone, theme);

    final card = Container(
      key: const ValueKey('subscription-card'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tone.withValues(alpha: 0.35)),
        color: Color.alphaBlend(
          tone.withValues(alpha: 0.06),
          theme.colorScheme.surface,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tone.withValues(alpha: 0.18),
                ),
                child: Icon(_icon(info), color: tone, size: 14),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  text.headline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: tone,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (onTap != null)
                Icon(
                  Icons.unfold_more,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
            ],
          ),
          if (text.detail.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              text.detail,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return card;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: card,
      ),
    );
  }
}
