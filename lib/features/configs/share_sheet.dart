import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_localizations.dart';
import '../../models/andvpn_models.dart';
import '../../services/file_pick.dart';
import '../../services/profile_share.dart';
import '../../widgets/share_qr.dart';

/// Share sheet — URI / JSON copy + QR + export file (desktop parity).
Future<void> showProfileShareSheet(
  BuildContext context,
  AndVpnConfig config,
) {
  final payload = profileSharePayload(config);
  final t = AppLocalizations.of(context);

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: SingleChildScrollView(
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
                if (!payload.qrCrowded) ...[
                  Center(child: ShareQr(data: payload.uri, size: 200)),
                  const SizedBox(height: 8),
                  Text(
                    t.shareQrHint,
                    textAlign: TextAlign.center,
                    style: Theme.of(ctx).textTheme.labelSmall?.copyWith(
                          color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 8),
                ] else
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.qr_code_2),
                    title: Text(t.shareQr),
                    subtitle: Text(t.shareQrCrowded),
                    enabled: false,
                  ),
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
                for (final protocol in config.protocols.where(
                  (entry) => entry.config.trim().isNotEmpty,
                ))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.copy_all_outlined),
                    title: Text(
                      t.shareCopyProtocolConfig(
                        protocol.displayName.trim().isNotEmpty
                            ? protocol.displayName
                            : protocol.protocol,
                      ),
                    ),
                    onTap: () async {
                      await Clipboard.setData(
                        ClipboardData(text: protocol.config),
                      );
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
                  leading: const Icon(Icons.ios_share),
                  title: Text(t.shareExportFile),
                  onTap: () async {
                    final ok = await FilePick().shareTextFile(
                      filename: payload.filename,
                      text: payload.json,
                    );
                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            ok ? t.shareExported : t.shareExportFailed,
                          ),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
