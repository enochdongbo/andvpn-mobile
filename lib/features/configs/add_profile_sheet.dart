import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../api/andvpn_api_client.dart';
import '../../l10n/app_localizations.dart';
import '../../models/andvpn_models.dart';
import '../../services/file_pick.dart';
import '../../services/profile_import.dart';
import '../../services/profile_store.dart';
import 'qr_scan_page.dart';

/// Desktop-parity “Add a profile” sheet: file · scan QR · QR image · paste.
Future<AndVpnConfig?> showAddProfileSheet(
  BuildContext context, {
  required ProfileStore store,
  required AndVpnApiClient api,
}) {
  return showModalBottomSheet<AndVpnConfig>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _AddProfileSheet(store: store, api: api),
  );
}

class _AddProfileSheet extends StatefulWidget {
  const _AddProfileSheet({required this.store, required this.api});

  final ProfileStore store;
  final AndVpnApiClient api;

  @override
  State<_AddProfileSheet> createState() => _AddProfileSheetState();
}

class _AddProfileSheetState extends State<_AddProfileSheet> {
  final _paste = TextEditingController();
  final _files = FilePick();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _paste.dispose();
    super.dispose();
  }

  Future<void> _import(String raw, {String? fileName}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final cfg =
          await ProfileImporter(widget.api).importText(raw, fileName: fileName);
      await widget.store.upsert(cfg);
      await widget.store.select(cfg.deviceId);
      if (!mounted) return;
      Navigator.pop(context, cfg);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _pickFile() async {
    final picked = await _files.pickConfigFile();
    if (picked == null || !mounted) return;
    await _import(picked.text, fileName: picked.name);
  }

  Future<void> _scanQr() async {
    final raw = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const QrScanPage()),
    );
    if (raw == null || raw.trim().isEmpty || !mounted) return;
    await _import(raw, fileName: 'qr-code');
  }

  Future<void> _pickQrImage() async {
    final path = await _files.pickQrImagePath();
    if (path == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final controller = MobileScannerController();
      BarcodeCapture? capture;
      try {
        capture = await controller.analyzeImage(path);
      } finally {
        await controller.dispose();
      }
      String? raw;
      if (capture != null) {
        for (final b in capture.barcodes) {
          final v = b.rawValue?.trim();
          if (v != null && v.isNotEmpty) {
            raw = v;
            break;
          }
        }
      }
      if (raw == null) {
        if (!mounted) return;
        setState(() {
          _busy = false;
          _error = AppLocalizations.of(context).qrNotFound;
        });
        return;
      }
      await _import(raw, fileName: 'qr-image');
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '${AppLocalizations.of(context).qrBadImage}: $error';
      });
    }
  }

  Future<void> _fromClipboardIntoPaste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (!mounted) return;
    if (text.isEmpty) {
      setState(() => _error = AppLocalizations.of(context).configsImportClipboardEmpty);
      return;
    }
    setState(() {
      _paste.text = text;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = (MediaQuery.sizeOf(context).height - bottom - 24)
        .clamp(0.0, MediaQuery.sizeOf(context).height)
        .toDouble();

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              fit: FlexFit.loose,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      t.importTitle,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      t.importHint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _error!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    _ImportOption(
                      icon: Icons.insert_drive_file_outlined,
                      title: t.importFileTitle,
                      subtitle: t.importFileSub,
                      onTap: _busy ? null : _pickFile,
                    ),
                    _ImportOption(
                      icon: Icons.qr_code_scanner,
                      title: t.importScanTitle,
                      subtitle: t.importScanSub,
                      onTap: _busy ? null : _scanQr,
                    ),
                    _ImportOption(
                      icon: Icons.image_outlined,
                      title: t.importImageTitle,
                      subtitle: t.importImageSub,
                      onTap: _busy ? null : _pickQrImage,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: Divider(color: theme.dividerColor)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            t.importOr,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        Expanded(child: Divider(color: theme.dividerColor)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(t.importPasteLabel, style: theme.textTheme.labelLarge),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _paste,
                      maxLines: 4,
                      enabled: !_busy,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: t.importPastePlaceholder,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: 8,
              overflowSpacing: 4,
              children: [
                TextButton.icon(
                  onPressed: _busy ? null : _fromClipboardIntoPaste,
                  icon: const Icon(Icons.content_paste, size: 18),
                  label: Text(t.configsImportClipboard),
                ),
                FilledButton(
                  onPressed: _busy || _paste.text.trim().isEmpty
                      ? null
                      : () => _import(_paste.text),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 48),
                  ),
                  child: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(t.importApply),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ImportOption extends StatelessWidget {
  const _ImportOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
