import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../config/app_version.dart';
import 'version_compare.dart';

enum UpdatePhase { idle, checking, available, upToDate, error }

class UpdateAsset {
  const UpdateAsset({
    required this.name,
    required this.url,
    required this.size,
  });

  final String name;
  final String url;
  final int? size;
}

/// Lean GitHub Releases check — automatic + manual (Settings).
///
/// Release metadata is kept separate from platform-specific download/install.
class UpdateChecker extends ChangeNotifier {
  UpdateChecker({
    HttpClient? httpClient,
    String? installedVersion,
    String? feedUrl,
    Duration startupDelay = const Duration(seconds: 4),
    DateTime Function() now = DateTime.now,
  })  : _http = httpClient ?? HttpClient(),
        installedVersion = installedVersion ?? AppVersion.current,
        feedUrl = feedUrl ?? AppVersion.releaseApiUrl,
        _now = now,
        _startupDelay = startupDelay;

  final HttpClient _http;
  final String installedVersion;
  final String feedUrl;
  final Duration _startupDelay;
  final DateTime Function() _now;

  UpdatePhase phase = UpdatePhase.idle;
  String remoteVersion = '';
  String? releasePageUrl;
  List<UpdateAsset> apkAssets = [];
  String? lastError;
  String? dismissedVersion;
  bool _ownsHttp = true;
  Timer? _startupTimer;
  Timer? _periodicTimer;
  DateTime? _lastCheckAt;

  bool get marqueeVisible {
    if (phase != UpdatePhase.available) return false;
    if (remoteVersion.isEmpty) return false;
    return dismissedVersion != normalizeVersion(remoteVersion);
  }

  String get openUrl {
    if (AppVersion.playStoreUrl.trim().isNotEmpty) {
      return AppVersion.playStoreUrl.trim();
    }
    if (releasePageUrl != null && releasePageUrl!.isNotEmpty) {
      return releasePageUrl!;
    }
    return AppVersion.openTarget;
  }

  /// Background check a few seconds after launch (same idea as desktop).
  void scheduleStartupCheck() {
    _startupTimer?.cancel();
    _startupTimer = Timer(_startupDelay, () {
      unawaited(check(userInitiated: false));
    });
    _periodicTimer?.cancel();
    _periodicTimer = Timer.periodic(
      const Duration(hours: 3),
      (_) => unawaited(checkIfStale()),
    );
  }

  /// A quiet look for a release published while the app stayed open. Does
  /// nothing when one is already on offer or the last look was recent.
  Future<void> checkIfStale() async {
    final last = _lastCheckAt;
    if (phase == UpdatePhase.available) return;
    if (last != null && _now().difference(last) < const Duration(minutes: 15)) {
      return;
    }
    await check(userInitiated: false);
  }

  /// Manual Settings action — always runs and surfaces snackbar-friendly phase.
  Future<UpdatePhase> check({bool userInitiated = true}) async {
    if (phase == UpdatePhase.checking) return phase;
    phase = UpdatePhase.checking;
    _lastCheckAt = _now();
    lastError = null;
    releasePageUrl = null;
    apkAssets = [];
    if (userInitiated) dismissedVersion = null;
    notifyListeners();

    try {
      final uri = Uri.parse(feedUrl);
      final req = await _http.getUrl(uri);
      req.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      req.headers.set('X-GitHub-Api-Version', '2022-11-28');
      req.headers
          .set(HttpHeaders.userAgentHeader, 'AndVPN-Mobile/$installedVersion');
      final res = await req.close().timeout(const Duration(seconds: 12));
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode == 404) {
        // No releases yet — treat as up to date, not an error for startup.
        phase = UpdatePhase.upToDate;
        remoteVersion = '';
        notifyListeners();
        return phase;
      }
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw StateError('Release feed HTTP ${res.statusCode}');
      }
      final json = jsonDecode(body);
      if (json is! Map) throw StateError('Unexpected release payload');
      if (json['draft'] == true) {
        phase = UpdatePhase.upToDate;
        notifyListeners();
        return phase;
      }

      final tag = (json['tag_name'] as String?) ?? '';
      final htmlUrl = json['html_url'] as String?;
      final assets = json['assets'];
      final apkAssets = <UpdateAsset>[];
      if (assets is List) {
        for (final a in assets) {
          if (a is! Map) continue;
          final name = (a['name'] as String?) ?? '';
          final url = a['browser_download_url'] as String?;
          if (url == null || !name.toLowerCase().endsWith('.apk')) continue;
          final size = a['size'];
          apkAssets.add(
            UpdateAsset(
              name: name,
              url: url,
              size: size is num ? size.toInt() : null,
            ),
          );
        }
      }

      if (shouldOfferUpdate(tag, [installedVersion])) {
        remoteVersion = normalizeVersion(tag);
        releasePageUrl = htmlUrl;
        this.apkAssets = apkAssets;
        phase = UpdatePhase.available;
      } else {
        remoteVersion = normalizeVersion(tag);
        phase = UpdatePhase.upToDate;
      }
      notifyListeners();
      return phase;
    } catch (e) {
      lastError = e.toString();
      phase = UpdatePhase.error;
      notifyListeners();
      return phase;
    }
  }

  void dismiss() {
    if (remoteVersion.isEmpty) return;
    dismissedVersion = normalizeVersion(remoteVersion);
    notifyListeners();
  }

  @override
  void dispose() {
    _startupTimer?.cancel();
    _periodicTimer?.cancel();
    if (_ownsHttp) {
      _http.close(force: true);
    }
    super.dispose();
  }

  /// Tests can inject a shared [HttpClient] without closing it.
  // ignore: use_setters_to_change_properties
  void adoptExternalHttpClient() => _ownsHttp = false;
}
