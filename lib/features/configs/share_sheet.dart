import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_localizations.dart';
import '../../models/andvpn_models.dart';
import '../../services/profile_share.dart';

/// Share stub — URI / JSON copy. QR deferred (keep pubspec lean).
Future<void> showProfileShareSheet(
  BuildContext context,
  AndVpnConfig config,
) {
  final payload = profileSharePayload(config);
  final t = AppLocalizations.of(context);

  return showModalBottomSheet<void>(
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
                t.shareTitle,
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                payload.filename,
                style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                      color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.link),
                title: Text(t.shareCopyUri),
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: payload.uri));
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(t.shareCopied)),
                    );
                  }
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.data_object),
                title: Text(t.shareCopyJson),
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: payload.json));
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(t.shareCopied)),
                    );
                  }
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.qr_code_2,
                  color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                ),
                title: Text(t.shareQrLater),
                subtitle: Text(t.shareQrHint),
                enabled: false,
              ),
            ],
          ),
        ),
      );
    },
  );
}
