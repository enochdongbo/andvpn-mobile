import 'package:andvpn_mobile/features/settings/releases_page.dart';
import 'package:andvpn_mobile/l10n/app_localizations.dart';
import 'package:andvpn_mobile/services/release_history.dart';
import 'package:andvpn_mobile/services/update_platform.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object> _release(String tag,
        {bool pre = false, bool draft = false}) =>
    {
      'tag_name': tag,
      'prerelease': pre,
      'draft': draft,
      'published_at': '2026-12-01T10:00:00Z',
      'html_url': 'https://example.test/$tag',
      'body': '# Title\n\n- **New** thing',
      'assets': [
        for (final abi in ['arm64-v8a', 'armeabi-v7a'])
          {
            'name': 'app-$abi-release.apk',
            'browser_download_url': 'https://example.test/$tag/$abi.apk',
            'size': 1,
          },
      ],
    };

final _feed = [
  _release('v0.2.10'),
  _release('v0.3.1'),
  _release('v0.3.0'),
  _release('v0.3.0-test.1', pre: true),
  _release('v9.9.9', draft: true),
];

class _History extends ReleaseHistory {
  @override
  Future<List<AppRelease>> load() async => ReleaseHistory.parse(_feed);
}

class _Platform implements UpdatePlatform {
  @override
  Future<List<String>> getSupportedAbis() async => ['armeabi-v7a'];
  @override
  Future<String> getUpdateCacheDirectory() async => '';
  @override
  Future<ApkInstallHandoff> installApk(String path) async =>
      ApkInstallHandoff.installerOpened;
}

void main() {
  test('only real releases are listed, newest first', () {
    final list = ReleaseHistory.parse(_feed);
    expect(list.map((r) => r.version), ['0.3.1', '0.3.0', '0.2.10']);
    expect(list.first.notes, '- New thing');
    expect(ReleaseHistory().url, endsWith('/releases?per_page=30'));
  });

  testWidgets('marks the installed one and explains going back',
      (tester) async {
    final opened = <String>[];
    var updated = 0;
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: ReleasesPage(
        installed: '0.3.0',
        history: _History(),
        platform: _Platform(),
        openUrl: (url) async {
          opened.add(url);
          return true;
        },
        onInstallLatest: () async => updated++,
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('Installed'), findsOneWidget);

    await tester.tap(find.text('0.3.1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Update'));
    expect(updated, 1);

    await tester.tap(find.text('0.2.10'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Install this version'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Uninstall AndVPN'), findsOneWidget);
    expect(opened, isEmpty);
    await tester.tap(find.text('Download'));
    await tester.pumpAndSettle();
    expect(opened, ['https://example.test/v0.2.10/armeabi-v7a.apk']);
  });
}
