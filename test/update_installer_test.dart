import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:andvpn_mobile/services/update_checker.dart';
import 'package:andvpn_mobile/services/update_installer.dart';
import 'package:andvpn_mobile/services/update_platform.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('downloads the matching ABI APK and reuses it after permission setup',
      () async {
    final cache = await Directory.systemTemp.createTemp('andvpn-update-test');
    addTearDown(() => cache.delete(recursive: true));
    final bytes = [0x50, 0x4b, 0x03, 0x04, ...utf8.encode('apk-pay')];
    final platform = _FakeUpdatePlatform(
      cache.path,
      supportedAbis: ['armeabi-v7a', 'arm64-v8a'],
      handoffs: [
        ApkInstallHandoff.permissionRequired,
        ApkInstallHandoff.installerOpened,
      ],
    );
    final http = _BinaryHttpClient(bytes);
    final installer = UpdateInstaller(platform: platform, httpClient: http);
    addTearDown(installer.dispose);

    final assets = [
      const UpdateAsset(
        name: 'app-arm64-v8a-release.apk',
        url: 'https://github.com/andvpn/app-arm64.apk',
        size: 12,
      ),
      const UpdateAsset(
        name: 'app-armeabi-v7a-release.apk',
        url: 'https://github.com/andvpn/app-armv7.apk',
        size: 11,
      ),
    ];

    expect(
      await installer.downloadAndInstall(version: '0.2.3', assets: assets),
      UpdateInstallPhase.permissionRequired,
    );
    expect(http.requestedUrls, ['https://github.com/andvpn/app-armv7.apk']);
    expect(installer.progress, 1);
    expect(
      await File(platform.installedPaths.single).readAsBytes(),
      bytes,
    );

    expect(
      await installer.downloadAndInstall(version: '0.2.3', assets: assets),
      UpdateInstallPhase.installerOpened,
    );
    expect(http.requestedUrls, ['https://github.com/andvpn/app-armv7.apk']);
    expect(platform.installedPaths, hasLength(2));
  });

  test('does not download an APK for an unsupported device ABI', () async {
    final cache = await Directory.systemTemp.createTemp('andvpn-update-abi');
    addTearDown(() => cache.delete(recursive: true));
    final platform = _FakeUpdatePlatform(
      cache.path,
      supportedAbis: ['x86_64'],
    );
    final http = _BinaryHttpClient(utf8.encode('unused'));
    final installer = UpdateInstaller(platform: platform, httpClient: http);
    addTearDown(installer.dispose);

    expect(
      await installer.downloadAndInstall(
        version: '0.2.3',
        assets: const [
          UpdateAsset(
            name: 'app-arm64-v8a-release.apk',
            url: 'https://github.com/andvpn/app-arm64.apk',
            size: 12,
          ),
        ],
      ),
      UpdateInstallPhase.error,
    );
    expect(http.requestedUrls, isEmpty);
    expect(installer.lastError, contains('compatible APK'));
  });

  test('rejects a non-APK response without launching the installer', () async {
    final cache =
        await Directory.systemTemp.createTemp('andvpn-update-invalid');
    addTearDown(() => cache.delete(recursive: true));
    final bytes = utf8.encode('<html>not an APK</html>');
    final platform = _FakeUpdatePlatform(
      cache.path,
      supportedAbis: ['arm64-v8a'],
    );
    final installer = UpdateInstaller(
      platform: platform,
      httpClient: _BinaryHttpClient(bytes),
    );
    addTearDown(installer.dispose);

    expect(
      await installer.downloadAndInstall(
        version: '0.2.3',
        assets: [
          UpdateAsset(
            name: 'app-arm64-v8a-release.apk',
            url: 'https://github.com/andvpn/app-arm64.apk',
            size: bytes.length,
          ),
        ],
      ),
      UpdateInstallPhase.error,
    );
    expect(installer.lastError, contains('not an APK archive'));
    expect(platform.installedPaths, isEmpty);
    expect(Directory(cache.path).listSync(), isEmpty);
  });
}

class _FakeUpdatePlatform implements UpdatePlatform {
  _FakeUpdatePlatform(
    this.cachePath, {
    required this.supportedAbis,
    List<ApkInstallHandoff> handoffs = const [],
  }) : handoffs = [...handoffs];

  final String cachePath;
  final List<String> supportedAbis;
  final List<ApkInstallHandoff> handoffs;
  final List<String> installedPaths = [];

  @override
  Future<String> getUpdateCacheDirectory() async => cachePath;

  @override
  Future<ApkInstallHandoff> installApk(String path) async {
    installedPaths.add(path);
    return handoffs.removeAt(0);
  }

  @override
  Future<List<String>> getSupportedAbis() async => supportedAbis;
}

class _BinaryHttpClient implements HttpClient {
  _BinaryHttpClient(this.bytes);

  final List<int> bytes;
  final List<String> requestedUrls = [];

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    requestedUrls.add(url.toString());
    return _BinaryHttpRequest(bytes);
  }

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _BinaryHttpRequest implements HttpClientRequest {
  _BinaryHttpRequest(this.bytes);

  final List<int> bytes;

  @override
  final HttpHeaders headers = _NoOpHttpHeaders();

  @override
  bool followRedirects = true;

  @override
  Future<HttpClientResponse> close({bool force = false}) async =>
      _BinaryHttpResponse(bytes);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _BinaryHttpResponse extends Stream<List<int>>
    implements HttpClientResponse {
  _BinaryHttpResponse(this.bytes);

  final List<int> bytes;

  @override
  int get statusCode => HttpStatus.ok;

  @override
  int get contentLength => bytes.length;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) =>
      Stream<List<int>>.value(bytes).listen(
        onData,
        onError: onError,
        onDone: onDone,
        cancelOnError: cancelOnError,
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoOpHttpHeaders implements HttpHeaders {
  @override
  void set(
    String name,
    Object value, {
    bool preserveHeaderCase = false,
  }) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
