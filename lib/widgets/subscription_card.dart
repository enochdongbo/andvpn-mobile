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
  });

  final String? profileName;
  final String? expiresAt;
  final VoidCallback? onImport;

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

  String _glyph(ExpiryInfo info) {
    switch (info.kind) {
      case ExpiryKind.none:
        return '∞';
      case ExpiryKind.expired:
      case ExpiryKind.today:
        return '!';
      case ExpiryKind.days:
        return info.tone == ExpiryTone.warn ? '!' : '◷';
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final name = profileName;

    if (name == null || name.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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

    return Container(
      key: const ValueKey('subscription-card'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tone.withValues(alpha: 0.35)),
        color: tone.withValues(alpha: 0.06),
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
                child: Text(
                  _glyph(info),
                  style: TextStyle(color: tone, fontSize: 12, height: 1),
                ),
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
  }
}
