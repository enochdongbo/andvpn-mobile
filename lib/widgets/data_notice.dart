import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// Says what data is used. Closes only with "I understand".
Future<void> showDataNotice(
  BuildContext context, {
  required VoidCallback onPrivacy,
}) {
  final t = AppLocalizations.of(context);
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: AlertDialog(
        title: Text(t.dataNoticeTitle),
        content: SingleChildScrollView(
          child: Text('${t.dataNoticeCollected}\n\n${t.dataNoticeUse}'),
        ),
        actions: [
          TextButton(onPressed: onPrivacy, child: Text(t.settingsPrivacy)),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t.dataNoticeAccept),
          ),
        ],
      ),
    ),
  );
}
