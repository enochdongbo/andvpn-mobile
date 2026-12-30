import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/andvpn_models.dart';
import '../../services/profile_names.dart';
import '../../services/vpn_fallback.dart';

/// Asks before a link or a file opened from outside the app adds a server:
/// whatever sent it would otherwise decide where this phone's traffic goes.
Future<bool> confirmImport(
  BuildContext context,
  AndVpnConfig incoming, {
  AndVpnConfig? replaces,
}) async {
  final t = AppLocalizations.of(context);
  final server = incoming.preferredProtocol?.endpoint.trim() ?? '';
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: Text(t.importConfirmTitle),
      content: SingleChildScrollView(
        child: Text(
          [
            '${incoming.deviceName.isEmpty ? typeName(incoming) : incoming.deviceName}'
                ' · ${protocolName(incoming.activeProtocol)}',
            if (server.isNotEmpty) '${t.importConfirmServer}: $server',
            if (replaces != null)
              t.importConfirmReplaces(replaces.displayLabel),
            t.importConfirmTrust,
          ].join('\n\n'),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(t.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(t.importConfirmAdd),
        ),
      ],
    ),
  );
  return ok ?? false;
}
