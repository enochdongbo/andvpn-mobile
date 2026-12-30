import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:andvpn_mobile/app.dart';
import 'package:andvpn_mobile/features/settings/about_page.dart';
import 'package:andvpn_mobile/features/settings/settings_page.dart';
import 'package:andvpn_mobile/services/update_checker.dart';
import 'package:andvpn_mobile/services/update_installer.dart';
import 'package:andvpn_mobile/services/update_platform.dart';
import 'package:andvpn_mobile/widgets/update_marquee.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The update path from start to finish against a made-up newer release, with
/// files named as our releases name them. Only Android's own install screen is
/// faked.
void main() {
  const apk = [0x50, 0x4b, 0x03, 0x04, 1, 2, 3, 4];
  const base = 'https://example.test/download';
  String feed(String tag) => jsonEncode({
        'tag_name': tag,
        'html_url': 'https://example.test/releases/$tag',
        'assets': [
          for (final abi in ['arm64-v8a', 'armeabi-v7a', 'x86_64'])
            {
              'name': 'app-$abi-release.apk',
              'browser_download_url': '$base/app-$abi-release.apk',
              'size': apk.length,
            },
        ],
      });

  testWidgets('banner, tap to install, and About finds the new release',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockStreamHandler(
      const EventChannel('com.andgroupco.andvpn/import_events'),
      MockStreamHandler.inline(onListen: (_, __) {}),
    );
    final cache = Directory.systemTemp.createTempSync('andvpn-update-flow');
    addTearDown(() => cache.deleteSync(recursive: true));
    final platform = _Platform(cache.path);
    final downloads = _Http((_) => apk);
    final updates = UpdateChecker(
      httpClient: _Http((_) => utf8.encode(feed('v9.0.0'))),
      installedVersion: '0.2.10',
      feedUrl: 'https://example.test/latest',
    );

    // Run for real from here: the download writes a file.
    await tester.runAsync(() async {
      await tester.pumpWidget(AndVpnApp(
        updates: updates,
        updateInstaller:
            UpdateInstaller(platform: platform, httpClient: downloads),
      ));
      await updates.check(userInitiated: false);
    });
    await tester.pump();
    expect(updates.marqueeVisible, isTrue);

    await tester.runAsync(() async {
      await tester.tap(find
          .descendant(
              of: find.byType(UpdateMarquee), matching: find.byType(InkWell))
          .first);
      for (var i = 0; i < 100 && platform.installed.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    await tester.pump();
    expect(
        downloads.asked.single.toString(), '$base/app-arm64-v8a-release.apk');
    expect(File(platform.installed.single).readAsBytesSync(), apk);

    updates.dismiss();
    await tester.pump();
    await tester.tap(find.byType(NavigationDestination).at(3));
    await tester.pump(const Duration(seconds: 1));
    Finder listOf(Type page) => find
        .descendant(of: find.byType(page), matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(find.text('About'), 200,
        scrollable: listOf(SettingsPage));
    await tester.ensureVisible(find.text('About'));
    await tester.pump();
    // Let the short notice at the bottom leave, so it is not over the row.
    await tester.pump(const Duration(seconds: 10));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('About'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(AboutPage), findsOneWidget);
    await tester.scrollUntilVisible(
        find.byIcon(Icons.system_update_alt_outlined), 200,
        scrollable: listOf(AboutPage));
    await tester.ensureVisible(find.byIcon(Icons.system_update_alt_outlined));
    await tester.pump();
    await tester.runAsync(() async {
      await tester.tap(find.byIcon(Icons.system_update_alt_outlined));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('9.0.0'), findsWidgets);
    expect(updates.marqueeVisible, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
  });

  test('looks again when the app comes back, but not every few seconds',
      () async {
    var now = DateTime(2026);
    var tag = 'v0.2.10';
    final http = _Http((_) => utf8.encode(feed(tag)));
    final updates = UpdateChecker(
      httpClient: http,
      installedVersion: '0.2.10',
      feedUrl: 'https://example.test/latest',
      now: () => now,
    );
    addTearDown(updates.dispose);
    await updates.check(userInitiated: false);

    tag = 'v0.3.0';
    now = now.add(const Duration(minutes: 1));
    await updates.checkIfStale();
    expect(updates.marqueeVisible, isFalse);

    now = now.add(const Duration(hours: 1));
    await updates.checkIfStale();
    expect(updates.marqueeVisible, isTrue);
    expect(http.asked, hasLength(2));
  });
}

class _Platform implements UpdatePlatform {
  _Platform(this.cache);
  final String cache;
  final installed = <String>[];

  @override
  Future<List<String>> getSupportedAbis() async => ['arm64-v8a'];

  @override
  Future<String> getUpdateCacheDirectory() async => cache;

  @override
  Future<ApkInstallHandoff> installApk(String path) async {
    installed.add(path);
    return ApkInstallHandoff.installerOpened;
  }
}

class _Http implements HttpClient {
  _Http(this.body);
  final List<int> Function(Uri) body;
  final asked = <Uri>[];

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    asked.add(url);
    return _Request(body(url));
  }

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Request implements HttpClientRequest {
  _Request(this.bytes);
  final List<int> bytes;

  @override
  final HttpHeaders headers = _Headers();

  @override
  Future<HttpClientResponse> close() async => _Response(bytes);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Response extends Stream<List<int>> implements HttpClientResponse {
  _Response(this.bytes);
  final List<int> bytes;

  @override
  int get statusCode => HttpStatus.ok;

  @override
  int get contentLength => bytes.length;

  @override
  StreamSubscription<List<int>> listen(void Function(List<int>)? onData,
          {Function? onError, void Function()? onDone, bool? cancelOnError}) =>
      Stream.value(bytes).listen(onData,
          onError: onError, onDone: onDone, cancelOnError: cancelOnError);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Headers implements HttpHeaders {
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
