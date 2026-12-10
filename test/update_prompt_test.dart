import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:andvpn_mobile/features/settings/about_page.dart';
import 'package:andvpn_mobile/l10n/app_localizations.dart';
import 'package:andvpn_mobile/services/update_checker.dart';
import 'package:andvpn_mobile/theme/andvpn_theme.dart';
import 'package:andvpn_mobile/vpn/vpn_service.dart';
import 'package:andvpn_mobile/widgets/update_prompt.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('About update notice is compact and offers Update and Later', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final updates = UpdateChecker(
      httpClient: _JsonHttpClient(
        jsonEncode({
          'tag_name': 'v0.2.6',
          'html_url':
              'https://github.com/enochdongbo/andvpn-mobile/releases/tag/v0.2.6',
          'assets': [],
        }),
      ),
      installedVersion: '0.2.5',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AndVpnTheme.dark(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: AboutPage(
          updates: updates,
          onInstallUpdate: () async {},
          vpn: VpnService(),
        ),
      ),
    );
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    final checkUpdates = find.ancestor(
      of: find.byIcon(Icons.system_update_alt_outlined),
      matching: find.byType(ListTile),
    );
    await tester.tap(checkUpdates);
    await tester.pumpAndSettle();

    expect(find.byType(UpdatePrompt), findsOneWidget);
    expect(find.text('Update'), findsOneWidget);
    expect(find.text('Later'), findsOneWidget);
    expect(tester.getSize(find.byType(SnackBar)).height, lessThan(100));
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(BottomSheet), findsNothing);

    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(find.byType(UpdatePrompt), findsNothing);
    expect(updates.marqueeVisible, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    updates.dispose();
  });

  testWidgets('Update prompt actions invoke their callbacks', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    var updateRequested = false;
    var laterRequested = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AndVpnTheme.dark(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: UpdatePrompt(
            version: '0.2.6',
            onUpdate: () => updateRequested = true,
            onLater: () => laterRequested = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Update'));
    await tester.pump();
    expect(updateRequested, isTrue);

    await tester.tap(find.text('Later'));
    await tester.pump();
    expect(laterRequested, isTrue);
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
