import 'dart:io';

import '../vpn/vpn_platform.dart';

typedef GeoAssetProgressCallback = void Function(
  String assetName,
  int receivedBytes,
  int? totalBytes,
);

typedef GeoAssetTransferProgress = void Function(
  int receivedBytes,
  int? totalBytes,
);

abstract interface class GeoAssetDownloader {
  Future<void> download(
    Uri uri,
    File destination, {
    GeoAssetTransferProgress? onProgress,
  });

  void close();
}

class IoGeoAssetDownloader implements GeoAssetDownloader {
  IoGeoAssetDownloader({HttpClient? client})
      : _client = client ?? HttpClient(),
        _ownsClient = client == null;

  static const _maxRedirects = 5;

  final HttpClient _client;
  final bool _ownsClient;

  @override
  Future<void> download(
    Uri uri,
    File destination, {
    GeoAssetTransferProgress? onProgress,
  }) async {
    var current = uri;
    for (var redirects = 0; redirects <= _maxRedirects; redirects++) {
      GeoAssetManager._requireHttps(current);
      final request = await _client.getUrl(current).timeout(
            const Duration(seconds: 20),
          );
      request.followRedirects = false;
      request.headers
        ..set(HttpHeaders.acceptHeader, 'application/octet-stream')
        ..set(HttpHeaders.userAgentHeader, 'AndVPN-Mobile-GeoAssets');

      final response = await request.close().timeout(
            const Duration(seconds: 30),
          );
      if (_isRedirect(response.statusCode)) {
        final location = response.headers.value(HttpHeaders.locationHeader);
        await response.drain<void>();
        if (location == null || redirects == _maxRedirects) {
          throw HttpException('Geo asset download exceeded redirect limit.',
              uri: GeoAssetManager._diagnosticUri(current));
        }
        current = current.resolve(location);
        GeoAssetManager._requireHttps(current);
        continue;
      }
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw HttpException(
          'Geo asset download returned HTTP ${response.statusCode}.',
          uri: GeoAssetManager._diagnosticUri(current),
        );
      }
      if (response.contentLength > GeoAssetManager.maxAssetBytes) {
        await response.drain<void>();
        throw StateError('Geo asset exceeds the download size limit.');
      }

      final sink = destination.openWrite();
      var received = 0;
      try {
        await for (final chunk
            in response.timeout(const Duration(seconds: 60))) {
          received += chunk.length;
          if (received > GeoAssetManager.maxAssetBytes) {
            throw StateError('Geo asset exceeds the download size limit.');
          }
          sink.add(chunk);
          onProgress?.call(
            received,
            response.contentLength > 0 ? response.contentLength : null,
          );
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
      return;
    }
    throw HttpException('Geo asset download exceeded redirect limit.',
        uri: GeoAssetManager._diagnosticUri(current));
  }

  bool _isRedirect(int statusCode) =>
      statusCode == HttpStatus.movedPermanently ||
      statusCode == HttpStatus.found ||
      statusCode == HttpStatus.seeOther ||
      statusCode == HttpStatus.temporaryRedirect ||
      statusCode == HttpStatus.permanentRedirect;

  @override
  void close() {
    if (_ownsClient) _client.close(force: true);
  }
}

class GeoAssetRecord {
  const GeoAssetRecord({
    required this.name,
    required this.isInstalled,
    this.sizeBytes,
  });

  final String name;
  final bool isInstalled;
  final int? sizeBytes;
}

class GeoAssetManager {
  GeoAssetManager({
    Future<Directory> Function()? dataDirectory,
    GeoAssetDownloader? downloader,
  })  : _dataDirectory = dataDirectory ?? _appDataDirectory,
        _downloader = downloader ?? IoGeoAssetDownloader();

  static const int maxAssetBytes = 50 * 1024 * 1024;
  static const String geoIpFileName = 'geoip.dat';
  static const String geoSiteFileName = 'geosite.dat';
  static const String defaultGeoSiteRepository = 'v2fly/domain-list-community';
  static const String geoIpRepository = 'v2fly/geoip';

  static const _assetNames = [geoIpFileName, geoSiteFileName];
  static final _repositoryPattern =
      RegExp(r'^[A-Za-z0-9][A-Za-z0-9_.-]*/[A-Za-z0-9][A-Za-z0-9_.-]*$');

  final Future<Directory> Function() _dataDirectory;
  final GeoAssetDownloader _downloader;

  Future<List<GeoAssetRecord>> listAssets() async {
    final directory = await _assetsDirectory();
    final records = <GeoAssetRecord>[];
    for (final name in _assetNames) {
      final file = File(_join(directory.path, name));
      final exists = await file.exists();
      final size = exists ? await file.length() : null;
      records.add(
        GeoAssetRecord(
          name: name,
          isInstalled: size != null && size > 0,
          sizeBytes: size,
        ),
      );
    }
    return records;
  }

  Future<GeoAssetRecord> importFile(
    String path, {
    String? fileName,
  }) async {
    final name = _assetNameFromPath(fileName ?? path);
    final source = File(path);
    if (!await source.exists()) {
      throw FileSystemException('Selected Geo asset does not exist.', path);
    }
    final sourceSize = await source.length();
    _validateSize(sourceSize);
    return _writeAsset(name, (temporary) async {
      final sink = temporary.openWrite();
      var received = 0;
      try {
        await for (final chunk in source.openRead()) {
          received += chunk.length;
          _validateSize(received, allowEmpty: true);
          sink.add(chunk);
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
    });
  }

  Future<GeoAssetRecord> importFromUrl(
    String rawUrl, {
    GeoAssetProgressCallback? onProgress,
  }) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null) {
      throw const FormatException('Enter a valid Geo asset URL.');
    }
    _requireHttps(uri);
    final segment = uri.pathSegments.isEmpty ? '' : uri.pathSegments.last;
    final name = _assetNameFromPath(segment);
    return _writeAsset(
      name,
      (temporary) => _downloader.download(
        uri,
        temporary,
        onProgress: (received, total) =>
            onProgress?.call(name, received, total),
      ),
    );
  }

  Future<List<GeoAssetRecord>> downloadLatest({
    String sourceRepository = defaultGeoSiteRepository,
    GeoAssetProgressCallback? onProgress,
  }) async {
    final repository = sourceRepository.trim();
    if (!_repositoryPattern.hasMatch(repository) ||
        repository.split('/').any((part) => part == '.' || part == '..')) {
      throw const FormatException(
        'Enter a GitHub repository as owner/name.',
      );
    }

    final downloads = [
      (
        name: geoSiteFileName,
        uri: Uri.https(
          'github.com',
          '$repository/releases/latest/download/dlc.dat',
        ),
      ),
      (
        name: geoIpFileName,
        uri: Uri.https(
          'github.com',
          '$geoIpRepository/releases/latest/download/geoip.dat',
        ),
      ),
    ];
    final records = <GeoAssetRecord>[];
    for (final download in downloads) {
      records.add(
        await _writeAsset(
          download.name,
          (temporary) => _downloader.download(
            download.uri,
            temporary,
            onProgress: (received, total) =>
                onProgress?.call(download.name, received, total),
          ),
        ),
      );
    }
    return records;
  }

  void dispose() => _downloader.close();

  Future<GeoAssetRecord> _writeAsset(
    String name,
    Future<void> Function(File temporary) write,
  ) async {
    final directory = await _assetsDirectory();
    final target = File(_join(directory.path, name));
    final suffix = DateTime.now().microsecondsSinceEpoch;
    final temporary = File('${target.path}.$suffix.part');
    final backup = File('${target.path}.$suffix.bak');
    var backedUp = false;
    try {
      await write(temporary);
      final size = await temporary.length();
      _validateSize(size);
      if (await target.exists()) {
        await target.rename(backup.path);
        backedUp = true;
      }
      try {
        await temporary.rename(target.path);
      } catch (_) {
        if (backedUp && await backup.exists()) {
          await backup.rename(target.path);
          backedUp = false;
        }
        rethrow;
      }
      if (backedUp) {
        await backup.delete();
        backedUp = false;
      }
      return GeoAssetRecord(name: name, isInstalled: true, sizeBytes: size);
    } finally {
      if (await temporary.exists()) await temporary.delete();
      if (backedUp && await backup.exists()) {
        if (!await target.exists()) {
          await backup.rename(target.path);
        } else {
          await backup.delete();
        }
      }
    }
  }

  Future<Directory> _assetsDirectory() async {
    final data = await _dataDirectory();
    final directory = Directory(_join(data.path, 'geo-assets'));
    if (!await directory.exists()) await directory.create(recursive: true);
    return directory;
  }

  String _assetNameFromPath(String path) {
    final filename = path.replaceAll('\\', '/').split('/').last.toLowerCase();
    return switch (filename) {
      geoIpFileName => geoIpFileName,
      geoSiteFileName || 'dlc.dat' => geoSiteFileName,
      _ => throw const FormatException(
          'Select a geoip.dat, geosite.dat, or dlc.dat file.',
        ),
    };
  }

  void _validateSize(int size, {bool allowEmpty = false}) {
    if ((!allowEmpty && size == 0) || size > maxAssetBytes) {
      throw StateError(
        size == 0
            ? 'Geo asset is empty.'
            : 'Geo asset exceeds the 50 MiB size limit.',
      );
    }
  }

  static Future<Directory> _appDataDirectory() async {
    final path = await VpnPlatform().getDataDir();
    if (path == null || path.isEmpty) {
      throw StateError('App-private storage is unavailable.');
    }
    return Directory(path);
  }

  static String _join(String directory, String file) =>
      '$directory${Platform.pathSeparator}$file';

  static Uri _diagnosticUri(Uri uri) => Uri(
        scheme: uri.scheme,
        host: uri.host,
        port: uri.hasPort ? uri.port : null,
        path: uri.path,
      );

  static void _requireHttps(Uri uri) {
    if (uri.scheme.toLowerCase() != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      throw const FormatException(
        'Geo asset URLs must use HTTPS and cannot include credentials.',
      );
    }
  }
}
