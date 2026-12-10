import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:andvpn_mobile/services/update_checker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('retains all APK assets from the latest release', () async {
    final updates = UpdateChecker(
      httpClient: _JsonHttpClient(
        jsonEncode({
          'tag_name': 'v0.2.3',
          'html_url':
              'https://github.com/enochdongbo/andvpn-mobile/releases/tag/v0.2.3',
          'assets': [
            {
              'name': 'app-arm64-v8a-release.apk',
              'browser_download_url':
                  'https://github.com/enochdongbo/andvpn-mobile/releases/download/v0.2.3/app-arm64-v8a-release.apk',
              'size': 24000000,
            },
            {
              'name': 'app-armeabi-v7a-release.apk',
              'browser_download_url':
                  'https://github.com/enochdongbo/andvpn-mobile/releases/download/v0.2.3/app-armeabi-v7a-release.apk',
              'size': 20000000,
            },
          ],
        }),
      ),
      installedVersion: '0.2.2',
      feedUrl:
          'https://api.github.com/repos/enochdongbo/andvpn-mobile/releases/latest',
    );

    expect(await updates.check(), UpdatePhase.available);
    expect(
      updates.apkAssets.map((asset) => asset.name).toList(),
      ['app-arm64-v8a-release.apk', 'app-armeabi-v7a-release.apk'],
    );

    updates.dispose();
  });
}

class _JsonHttpClient implements HttpClient {
  _JsonHttpClient(this.body);

  final String body;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _JsonHttpRequest(body);

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _JsonHttpRequest implements HttpClientRequest {
  _JsonHttpRequest(this.body);

  final String body;

  @override
  final HttpHeaders headers = _NoOpHttpHeaders();

  @override
  bool followRedirects = true;

  @override
  Future<HttpClientResponse> close({bool force = false}) async =>
      _JsonHttpResponse(body);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _JsonHttpResponse extends Stream<List<int>>
    implements HttpClientResponse {
  _JsonHttpResponse(this.body);

  final String body;

  @override
  int get statusCode => HttpStatus.ok;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) =>
      Stream<List<int>>.value(utf8.encode(body)).listen(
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
