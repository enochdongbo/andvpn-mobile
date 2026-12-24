import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/andvpn_models.dart';
import '../../services/vpn_fallback.dart';

const _protocolOrder = [
  'V2RAY',
  'OPENVPN',
  'AMNEZIAWG',
  'WIREGUARD',
  'IPSEC',
  'OPENCONNECT',
  'SOFTETHER',
];

/// Returned by the picker when the person chooses Automatic.
const automaticChoice = 'AUTO';

Color _accent(String id) {
  switch (id.toUpperCase()) {
    case 'WIREGUARD':
    case 'AMNEZIAWG':
      return const Color(0xFF2563EB);
    case 'OPENVPN':
      return const Color(0xFFF97316);
    case 'IPSEC':
      return const Color(0xFF8B5CF6);
    case 'OPENCONNECT':
      return const Color(0xFF06B6D4);
    case 'SOFTETHER':
      return const Color(0xFF10B981);
    case 'V2RAY':
      return const Color(0xFFEC4899);
    default:
      return const Color(0xFF2563EB);
  }
}

Future<String?> showProtocolPickerSheet(
  BuildContext context, {
  required AndVpnConfig profile,
  bool automatic = false,
}) {
  final configured = profile.protocolIds.map((e) => e.toUpperCase()).toSet();
  final selected = profile.activeProtocol.trim().toUpperCase();
  final t = AppLocalizations.of(context);
  final fromAndVpn = profile.fromAndVpn;
  // What works comes first; what does not yet sits under its own heading.
  final ready = [
    for (final id in _protocolOrder)
      if (!isNotYet(id, fromAndVpn: fromAndVpn)) id,
  ];
  final later = [
    for (final id in _protocolOrder)
      if (isNotYet(id, fromAndVpn: fromAndVpn)) id,
  ];

  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) {
      final maxHeight = MediaQuery.sizeOf(ctx).height * 0.85;
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  t.protocolChoose,
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.autorenew),
                  title: Text(t.protocolAuto),
                  subtitle: Text(t.protocolAutoHint),
                  trailing: automatic
                      ? Icon(Icons.check,
                          color: Theme.of(ctx).colorScheme.primary)
                      : null,
                  onTap: () => Navigator.pop(ctx, automaticChoice),
                ),
                for (final id in [...ready, ...later]) ...[
                  if (later.isNotEmpty && id == later.first)
                    Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 4),
                      child: Text(
                        t.protocolNotYet,
                        style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                              color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 10,
                      height: 36,
                      decoration: BoxDecoration(
                        color: _accent(id),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    title: Text(protocolName(id)),
                    subtitle: Text(
                      !hasEngine(id)
                          ? t.protocolUnsupported
                          : later.contains(id)
                              ? t.protocolNotYetHint
                              : configured.contains(id)
                                  ? t.protocolConfigured
                                  : t.protocolPlanned,
                    ),
                    trailing: !automatic && selected == id
                        ? Icon(Icons.check,
                            color: Theme.of(ctx).colorScheme.primary)
                        : null,
                    enabled: hasEngine(id) &&
                        (configured.contains(id) || configured.isEmpty),
                    onTap: hasEngine(id) &&
                            (configured.contains(id) || configured.isEmpty)
                        ? () => Navigator.pop(ctx, id)
                        : null,
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}
