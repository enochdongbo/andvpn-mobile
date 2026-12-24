import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:andvpn_mobile/config/app_version.dart';
import 'package:andvpn_mobile/services/update_checker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String release(String tag) => jsonEncode({'tag_name': tag, 'assets': []});

  Future<(UpdateChecker, _Http)> check(
      Map<String, (int, String)> answers) async {
    final http = _Http(answers);
    final updates = UpdateChecker(httpClient: http, installedVersion: '0.3.1');
    addTearDown(updates.dispose);
    await updates.check();
    return (updates, http);
  }

  test('the release file is enough, the API is not asked', () async {
    final (updates, http) = await check({
      AppVersion.updateFileUrl: (200, release('v0.3.2')),
    });
    expect(updates.remoteVersion, '0.3.2');
    expect(updates.marqueeVisible, isTrue);
    expect(http.asked, [AppVersion.updateFileUrl]);
  });

  for (final (what, answer) in [
    ('a release has no file', (404, 'Not Found')),
    ('the file is not readable', (200, '<html>')),
  ]) {
    test('the API is asked when $what', () async {
      final (updates, http) = await check({
        AppVersion.updateFileUrl: answer,
        AppVersion.releaseApiUrl: (200, release('v0.3.2')),
      });
      expect(updates.remoteVersion, '0.3.2');
      expect(
          http.asked, [AppVersion.updateFileUrl, AppVersion.releaseApiUrl]);
    });
  }

  test('the script writes a file the app understands', () async {
    final made = await Process.run('python3',
        ['scripts/make-update-feed.py', 'v0.3.2', 'o/r', 'pubspec.yaml']);
    expect(made.exitCode, 0, reason: '${made.stderr}');
    final (updates, _) = await check({
      AppVersion.updateFileUrl: (200, made.stdout as String),
    });
    expect(updates.remoteVersion, '0.3.2');
    expect(updates.releasePageUrl, 'https://github.com/o/r/releases/tag/v0.3.2');
  });
}

class _Http implements HttpClient {
  _Http(this.answers);
  final Map<String, (int, String)> answers;
  final asked = <String>[];

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    asked.add('$url');
    return _Request(answers['$url'] ?? (404, ''));
  }

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Request implements HttpClientRequest {
  _Request(this.answer);
  final (int, String) answer;

  @override
  final HttpHeaders headers = _Headers();

  @override
  Future<HttpClientResponse> close() async => _Response(answer);

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Response extends Stream<List<int>> implements HttpClientResponse {
  _Response(this.answer);
  final (int, String) answer;

  @override
  int get statusCode => answer.$1;

  @override
  StreamSubscription<List<int>> listen(void Function(List<int>)? onData,
          {Function? onError, void Function()? onDone, bool? cancelOnError}) =>
      Stream.value(utf8.encode(answer.$2)).listen(onData,
          onError: onError, onDone: onDone, cancelOnError: cancelOnError);

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Headers implements HttpHeaders {
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}
