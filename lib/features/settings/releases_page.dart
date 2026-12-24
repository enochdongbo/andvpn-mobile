import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../config/app_version.dart';
import '../../l10n/app_localizations.dart';
import '../../services/release_history.dart';
import '../../services/update_platform.dart';
import '../../services/version_compare.dart';

/// All published versions, so someone can go back if a new one does not work.
///
/// Android never installs an older version over a newer one. The older package
/// is downloaded by the browser, which keeps the file when AndVPN is removed.
class ReleasesPage extends StatefulWidget {
  const ReleasesPage({
    super.key,
    required this.openUrl,
    required this.onInstallLatest,
    this.history,
    this.platform,
    this.installed = AppVersion.current,
  });

  final Future<bool> Function(String url) openUrl;
  final Future<void> Function() onInstallLatest;
  final ReleaseHistory? history;
  final UpdatePlatform? platform;
  final String installed;

  @override
  State<ReleasesPage> createState() => _ReleasesPageState();
}

class _ReleasesPageState extends State<ReleasesPage> {
  late Future<List<AppRelease>> _releases = _load();

  Future<List<AppRelease>> _load() =>
      (widget.history ?? ReleaseHistory()).load();

  Future<void> _open(AppRelease release) async {
    var url = release.page;
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        final platform = widget.platform ?? MethodChannelUpdatePlatform();
        url = release.assetFor(await platform.getSupportedAbis())?.url ?? url;
      } catch (_) {
        // The release page lists every package.
      }
    }
    final opened = await widget.openUrl(url);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(url)));
    }
  }

  Future<void> _goBack(AppRelease release) async {
    final t = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.releasesGoBackTitle(release.version)),
        content: SingleChildScrollView(child: Text(t.releasesGoBackSteps)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(t.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t.releasesDownload),
          ),
        ],
      ),
    );
    if (ok == true) await _open(release);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(t.releasesTitle)),
      body: FutureBuilder<List<AppRelease>>(
        future: _releases,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final releases = snapshot.data;
          if (releases == null || releases.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(t.releasesFailed, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => setState(() {
                        _releases = _load();
                      }),
                      child: Text(t.releasesRetry),
                    ),
                    TextButton(
                      onPressed: () => widget.openUrl(
                        AppVersion.updatePageUrl
                            .replaceFirst(RegExp(r'/latest$'), ''),
                      ),
                      child: Text(t.releasesOpenPage),
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.separated(
            itemCount: releases.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final r = releases[i];
              final order = compareVersions(r.version, widget.installed);
              final date = r.date == null
                  ? ''
                  : MaterialLocalizations.of(context)
                      .formatMediumDate(r.date!.toLocal());
              return ExpansionTile(
                title: Text(
                  r.version,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  [
                    if (date.isNotEmpty) date,
                    if (order == 0) t.releasesInstalled,
                  ].join(' · '),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (r.notes.isNotEmpty)
                    Text(r.notes, style: theme.textTheme.bodySmall),
                  if (order != 0) ...[
                    const SizedBox(height: 8),
                    order > 0
                        ? FilledButton(
                            onPressed: widget.onInstallLatest,
                            child: Text(t.updateNow),
                          )
                        : OutlinedButton(
                            onPressed: () => _goBack(r),
                            child: Text(t.releasesInstallThis),
                          ),
                  ],
                ],
              );
            },
          );
        },
      ),
    );
  }
}
