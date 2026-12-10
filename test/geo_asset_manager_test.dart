import 'dart:io';

import 'package:andvpn_mobile/services/geo_asset_manager.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory root;
  late _FakeGeoAssetDownloader downloader;
  late GeoAssetManager manager;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('andvpn-geo-');
    downloader = _FakeGeoAssetDownloader();
    manager = GeoAssetManager(
      dataDirectory: () async => root,
      downloader: downloader,
    );
  });

  tearDown(() async {
    manager.dispose();
    if (await root.exists()) await root.delete(recursive: true);
  });

  test('imports named data files into app-private storage', () async {
    final source = File('${root.path}${Platform.pathSeparator}geoip.dat');
    await source.writeAsBytes([1, 2, 3, 4]);

    final imported = await manager.importFile(
      source.path,
      fileName: 'geoip.dat',
    );
    final stored = File(
      '${root.path}${Platform.pathSeparator}geo-assets'
      '${Platform.pathSeparator}geoip.dat',
    );

    expect(imported.name, GeoAssetManager.geoIpFileName);
    expect(imported.isInstalled, isTrue);
    expect(imported.sizeBytes, 4);
    expect(await stored.readAsBytes(), [1, 2, 3, 4]);

    final assets = await manager.listAssets();
    expect(assets.singleWhere((asset) => asset.name == 'geoip.dat').isInstalled,
        isTrue);
    expect(
      assets.singleWhere((asset) => asset.name == 'geosite.dat').isInstalled,
      isFalse,
    );
  });

  test('URL import requires HTTPS and maps dlc.dat to geosite.dat', () async {
    await expectLater(
      manager.importFromUrl('http://files.example/geoip.dat'),
      throwsA(isA<FormatException>()),
    );
    expect(downloader.requestedUris, isEmpty);

    final uri = Uri.https('files.example', '/releases/dlc.dat');
    downloader.bodies[uri] = [8, 9];

    final imported = await manager.importFromUrl(uri.toString());

    expect(imported.name, GeoAssetManager.geoSiteFileName);
    expect(imported.sizeBytes, 2);
    expect(downloader.requestedUris, [uri]);
  });

  test('latest downloads stage geosite and geoip from their repositories',
      () async {
    final geositeUrl = Uri.https(
      'github.com',
      'example/domain-list/releases/latest/download/dlc.dat',
    );
    final geoipUrl = Uri.https(
      'github.com',
      'v2fly/geoip/releases/latest/download/geoip.dat',
    );
    downloader.bodies
      ..[geositeUrl] = [1, 2]
      ..[geoipUrl] = [3, 4, 5];

    final downloaded =
        await manager.downloadLatest(sourceRepository: 'example/domain-list');

    expect(downloaded.map((asset) => asset.name).toList(), [
      GeoAssetManager.geoSiteFileName,
      GeoAssetManager.geoIpFileName,
    ]);
    expect(downloaded.map((asset) => asset.sizeBytes).toList(), [2, 3]);
    expect(downloader.requestedUris, [geositeUrl, geoipUrl]);
  });

  test('rejects invalid repositories before making network requests', () async {
    await expectLater(
      manager.downloadLatest(sourceRepository: 'not-a-repository'),
      throwsA(isA<FormatException>()),
    );
    expect(downloader.requestedUris, isEmpty);
  });

  test('failed replacement leaves the previously staged asset untouched',
      () async {
    final source = File('${root.path}${Platform.pathSeparator}geoip.dat');
    await source.writeAsBytes([1, 2, 3]);
    await manager.importFile(source.path, fileName: 'geoip.dat');
    manager.dispose();

    final failingManager = GeoAssetManager(
      dataDirectory: () async => root,
      downloader: _FailingGeoAssetDownloader(),
    );
    addTearDown(failingManager.dispose);
    final uri = Uri.https('files.example', '/geoip.dat');

    await expectLater(
      failingManager.importFromUrl(uri.toString()),
      throwsA(isA<StateError>()),
    );

    final stored = File(
      '${root.path}${Platform.pathSeparator}geo-assets'
      '${Platform.pathSeparator}geoip.dat',
    );
    expect(await stored.readAsBytes(), [1, 2, 3]);
  });
}

class _FakeGeoAssetDownloader implements GeoAssetDownloader {
  final Map<Uri, List<int>> bodies = {};
  final List<Uri> requestedUris = [];

  @override
  Future<void> download(
    Uri uri,
    File destination, {
    GeoAssetTransferProgress? onProgress,
  }) async {
    requestedUris.add(uri);
    final body = bodies[uri];
    if (body == null) throw StateError('No fake body configured for $uri');
    await destination.writeAsBytes(body);
    onProgress?.call(body.length, body.length);
  }

  @override
  void close() {}
}

class _FailingGeoAssetDownloader implements GeoAssetDownloader {
  @override
  Future<void> download(
    Uri uri,
    File destination, {
    GeoAssetTransferProgress? onProgress,
  }) async {
    await destination.writeAsBytes([9]);
    throw StateError('transfer failed');
  }

  @override
  void close() {}
}
