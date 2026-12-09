import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// Language settings stub — OS default + en / zh / fr (desktop split).
class LanguagePage extends StatelessWidget {
  const LanguagePage({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  /// null = follow OS
  final Locale? selected;
  final ValueChanged<Locale?> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final options = <(Locale?, String)>[
      (null, t.languageSystem),
      (const Locale('en'), 'English'),
      (const Locale('zh'), '中文'),
      (const Locale('fr'), 'Français'),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(t.settingsLanguage)),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Text(
              t.languageHint,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          for (final (locale, label) in options)
            RadioListTile<Locale?>(
              value: locale,
              groupValue: selected,
              title: Text(label),
              onChanged: (v) => onChanged(v),
            ),
        ],
      ),
    );
  }
}
