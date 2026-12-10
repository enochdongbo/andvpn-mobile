import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:andvpn_mobile/api/andvpn_api_client.dart';
import 'package:andvpn_mobile/features/servers/servers_page.dart';
import 'package:andvpn_mobile/l10n/app_localizations.dart';
import 'package:andvpn_mobile/services/profile_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the primary-host fallback and API error when offline',
      (tester) async {
    final api = AndVpnApiClient(
      httpClient: _FailureHttpClient(),
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: ServersPage(
          store: ProfileStore(),
          api: api,
          visible: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Primary Server · Current'), findsOneWidget);
    expect(
        find.text('vs.andgroupco.com · WIREGUARD, OPENVPN, V2RAY, '
            'IPSEC, SOFTETHER, OPENCONNECT'),
        findsOneWidget);
    expect(find.textContaining('Live server list returned HTTP 503'),
        findsOneWidget);
    expect(find.textContaining('primary-host fallback'), findsOneWidget);
  });
}

class _FailureHttpClient implements HttpClient {
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _FailureHttpRequest();

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FailureHttpRequest implements HttpClientRequest {
  @override
  final HttpHeaders headers = _NoOpHttpHeaders();

  @override
  bool followRedirects = true;

  @override
  Future<HttpClientResponse> close({bool force = false}) async =>
      _FailureHttpResponse();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FailureHttpResponse extends Stream<List<int>>
    implements HttpClientResponse {
  @override
  int get statusCode => HttpStatus.serviceUnavailable;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) =>
      Stream<List<int>>.value(utf8.encode('{"error":"unavailable"}')).listen(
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
