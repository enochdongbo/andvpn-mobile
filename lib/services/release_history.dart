import 'dart:convert';
import 'dart:io';

import '../config/app_version.dart';
import 'update_checker.dart';
import 'version_compare.dart';

/// One published version a customer can install.
class AppRelease {
  const AppRelease({
    required this.version,
    required this.date,
    required this.notes,
    required this.assets,
    required this.page,
  });

  final String version;
  final DateTime? date;
  final String notes;
  final List<UpdateAsset> assets;
  final String page;

  /// The package for this phone, or null when the release has none.
  UpdateAsset? assetFor(List<String> abis) {
    for (final abi in abis) {
      for (final asset in assets) {
        if (asset.name.toLowerCase().contains(abi.toLowerCase())) return asset;
      }
    }
    return null;
  }
}

/// Reads the public list of releases, newest first. Drafts, pre-releases and
/// anything named as a test build stay hidden.
class ReleaseHistory {
  ReleaseHistory({HttpClient? httpClient, String? url})
      : _http = httpClient ?? HttpClient(),
        url = url ??
            AppVersion.releaseApiUrl
                .replaceFirst(RegExp(r'/latest$'), '?per_page=30');

  final HttpClient _http;
  final String url;

  Future<List<AppRelease>> load() async {
    final request = await _http.getUrl(Uri.parse(url));
    request.headers
        .set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
    request.headers.set(HttpHeaders.userAgentHeader, 'AndVPN-Mobile');
    final response = await request.close().timeout(const Duration(seconds: 15));
    final body = await response.transform(utf8.decoder).join();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('Release list HTTP ${response.statusCode}');
    }
    return parse(jsonDecode(body));
  }

  static List<AppRelease> parse(Object? json) {
    final releases = <AppRelease>[];
    for (final item in json is List ? json : const []) {
      if (item is! Map) continue;
      final tag = (item['tag_name'] as String?) ?? '';
      if (item['draft'] == true || item['prerelease'] == true) continue;
      if (tag.isEmpty || tag.toLowerCase().contains('test')) continue;
      releases.add(AppRelease(
        version: normalizeVersion(tag),
        date: DateTime.tryParse((item['published_at'] as String?) ?? ''),
        notes: _shortNotes((item['body'] as String?) ?? ''),
        page: (item['html_url'] as String?) ?? AppVersion.updatePageUrl,
        assets: [
          for (final a in (item['assets'] as List?) ?? const [])
            if (a is Map &&
                (a['name'] as String? ?? '').toLowerCase().endsWith('.apk') &&
                (a['browser_download_url'] as String? ?? '')
                    .startsWith('https://'))
              UpdateAsset(
                name: a['name'] as String,
                url: a['browser_download_url'] as String,
                size: (a['size'] as num?)?.toInt(),
              ),
        ],
      ));
    }
    releases.sort((a, b) => compareVersions(b.version, a.version));
    return releases;
  }

  /// The first few lines of the notes, without markdown marks.
  static String _shortNotes(String body) {
    final lines = body
        .split('\n')
        .map((l) => l.trim().replaceAll(RegExp(r'[*`]'), ''))
        .where((l) => l.isNotEmpty && !l.startsWith('#'))
        .take(4)
        .join('\n');
    return lines.length <= 240 ? lines : '${lines.substring(0, 239)}…';
  }
}
