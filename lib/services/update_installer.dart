import 'dart:io';

import 'package:flutter/foundation.dart';

import 'update_checker.dart';
import 'update_platform.dart';

enum UpdateInstallPhase {
  idle,
  downloading,
  permissionRequired,
  installerOpened,
  error,
}

class UpdateInstaller extends ChangeNotifier {
  UpdateInstaller({
    required UpdatePlatform platform,
    HttpClient? httpClient,
  })  : _platform = platform,
        _http = httpClient ?? HttpClient(),
        _ownsHttp = httpClient == null;

  static const int _maxApkBytes = 100 * 1024 * 1024;

  final UpdatePlatform _platform;
  final HttpClient _http;
  final bool _ownsHttp;

  UpdateInstallPhase phase = UpdateInstallPhase.idle;
  double? progress;
  String? lastError;
  bool _disposed = false;

  Future<UpdateInstallPhase> downloadAndInstall({
    required String version,
    required List<UpdateAsset> assets,
  }) async {
    if (phase == UpdateInstallPhase.downloading) return phase;
    final path = await download(version: version, assets: assets);
    if (path == null) return phase;
    try {
      final handoff = await _platform.installApk(path);
      phase = switch (handoff) {
        ApkInstallHandoff.permissionRequired =>
          UpdateInstallPhase.permissionRequired,
        ApkInstallHandoff.installerOpened => UpdateInstallPhase.installerOpened,
      };
    } catch (error) {
      lastError = error.toString();
      phase = UpdateInstallPhase.error;
    }
    _notifyListeners();
    return phase;
  }

  /// Fetches this phone's package without installing it. Null when that fails.
  Future<String?> download({
    required String version,
    required List<UpdateAsset> assets,
  }) async {
    if (phase == UpdateInstallPhase.downloading) return null;

    phase = UpdateInstallPhase.downloading;
    progress = null;
    lastError = null;
    _notifyListeners();

    try {
      final abis = await _platform.getSupportedAbis();
      final asset = _selectAsset(assets, abis);
      if (asset == null) {
        throw StateError('No compatible APK is available for this device.');
      }

      final uri = Uri.tryParse(asset.url);
      if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
        throw const FormatException('The APK download URL is not HTTPS.');
      }
      if (asset.size != null &&
          (asset.size! <= 0 || asset.size! > _maxApkBytes)) {
        throw StateError(
            'The APK size is invalid or exceeds the download limit.');
      }

      final cachePath = await _platform.getUpdateCacheDirectory();
      final updateDirectory = Directory(cachePath);
      await updateDirectory.create(recursive: true);

      final safeVersion = version.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final apkFile = File(
        '${updateDirectory.path}${Platform.pathSeparator}'
        'AndVPN-$safeVersion-${_abiForAsset(asset.name)}.apk',
      );
      if (!await _isCached(apkFile, asset.size)) {
        if (await apkFile.exists()) await apkFile.delete();
        await _download(uri, asset, apkFile);
      } else {
        progress = 1;
      }
      phase = UpdateInstallPhase.idle;
      _notifyListeners();
      return apkFile.path;
    } catch (error) {
      lastError = error.toString();
      phase = UpdateInstallPhase.error;
      _notifyListeners();
      return null;
    }
  }

  UpdateAsset? _selectAsset(List<UpdateAsset> assets, List<String> abis) {
    for (final abi in abis) {
      if (abi != 'arm64-v8a' && abi != 'armeabi-v7a') continue;
      for (final asset in assets) {
        if (asset.name.toLowerCase().contains(abi)) return asset;
      }
    }
    return null;
  }

  String _abiForAsset(String name) {
    for (final abi in const ['arm64-v8a', 'armeabi-v7a']) {
      if (name.toLowerCase().contains(abi)) return abi;
    }
    throw StateError('The selected APK has no supported architecture.');
  }

  Future<bool> _isCached(File file, int? expectedSize) async {
    if (expectedSize == null || !await file.exists()) return false;
    return await file.length() == expectedSize;
  }

  Future<void> _download(Uri uri, UpdateAsset asset, File apkFile) async {
    final partialFile = File('${apkFile.path}.part');
    var completed = false;
    try {
      final request = await _http.getUrl(uri).timeout(
            const Duration(seconds: 20),
          );
      request.headers.set(
        HttpHeaders.acceptHeader,
        'application/vnd.android.package-archive',
      );
      request.headers.set(HttpHeaders.userAgentHeader, 'AndVPN-Mobile-Updater');

      final response = await request.close().timeout(
            const Duration(seconds: 30),
          );
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException(
          'APK download returned HTTP ${response.statusCode}.',
          uri: uri,
        );
      }
      if (response.contentLength > _maxApkBytes) {
        throw StateError('The APK exceeds the download limit.');
      }

      final sink = partialFile.openWrite();
      var received = 0;
      final header = <int>[];
      try {
        await for (final chunk
            in response.timeout(const Duration(seconds: 60))) {
          received += chunk.length;
          if (received > _maxApkBytes ||
              (asset.size != null && received > asset.size!)) {
            throw StateError('The APK exceeded its expected size.');
          }
          if (header.length < 4) {
            header.addAll(chunk.take(4 - header.length));
          }
          sink.add(chunk);
          final total = asset.size ??
              (response.contentLength > 0 ? response.contentLength : 0);
          progress =
              total > 0 ? (received / total).clamp(0, 1).toDouble() : null;
          _notifyListeners();
        }
        await sink.flush();
      } finally {
        await sink.close();
      }

      if (received == 0 || (asset.size != null && received != asset.size)) {
        throw StateError('The APK download was incomplete.');
      }
      if (header.length < 4 ||
          header[0] != 0x50 ||
          header[1] != 0x4b ||
          header[2] != 0x03 ||
          header[3] != 0x04) {
        throw const FormatException(
            'The downloaded file is not an APK archive.');
      }
      await partialFile.rename(apkFile.path);
      progress = 1;
      completed = true;
    } finally {
      if (!completed && await partialFile.exists()) {
        await partialFile.delete();
      }
    }
  }

  void _notifyListeners() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    if (_ownsHttp) _http.close(force: true);
    super.dispose();
  }
}
