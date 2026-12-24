import 'dart:io';

import 'package:andvpn_mobile/services/auto_update.dart';
import 'package:andvpn_mobile/services/update_checker.dart';
import 'package:andvpn_mobile/services/update_installer.dart';
import 'package:andvpn_mobile/services/update_platform.dart';
import 'package:flutter_test/flutter_test.dart';

class _Installer extends UpdateInstaller {
  _Installer() : super(platform: MethodChannelUpdatePlatform());
  var downloads = 0;

  @override
  Future<String?> download({
    required String version,
    required List<UpdateAsset> assets,
  }) async {
    downloads++;
    return '/cache/$version.apk';
  }
}

class _Quiet implements QuietUpdates {
  _Quiet({this.wifi = true});
  bool wifi;
  final installed = <String>[];

  @override
  Future<bool> unmetered() async => wifi;
  @override
  Future<bool> installQuietly(String path) async {
    installed.add(path);
    return true;
  }
}

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('andvpn-auto'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<(AutoUpdate, UpdateChecker, _Installer)> start(_Quiet quiet) async {
    final updates = UpdateChecker(installedVersion: '0.3.2');
    final installer = _Installer();
    final auto = AutoUpdate(
      updates: updates,
      installer: installer,
      quiet: quiet,
      dataDir: () async => dir.path,
      delay: const Duration(milliseconds: 20),
    );
    await auto.start();
    addTearDown(() {
      auto.dispose();
      updates.dispose();
    });
    return (auto, updates, installer);
  }

  void offer(UpdateChecker updates) {
    updates
      ..remoteVersion = '0.3.3'
      ..phase = UpdatePhase.available;
    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    updates.notifyListeners();
  }

  Future<void> wait() => Future<void>.delayed(const Duration(milliseconds: 80));

  test('fetches once on Wi-Fi and installs after the app is left', () async {
    final quiet = _Quiet();
    final (auto, updates, installer) = await start(quiet);
    offer(updates);
    offer(updates);
    await wait();
    expect(installer.downloads, 1);
    expect(quiet.installed, isEmpty);
    auto.appHidden();
    await wait();
    expect(quiet.installed, ['/cache/0.3.3.apk']);
  });

  test('coming straight back cancels the install', () async {
    final quiet = _Quiet();
    final (auto, updates, _) = await start(quiet);
    offer(updates);
    await wait();
    auto
      ..appHidden()
      ..appShown();
    await wait();
    expect(quiet.installed, isEmpty);
  });

  test('nothing is fetched on mobile data or when switched off', () async {
    final (_, updates, installer) = await start(_Quiet(wifi: false));
    offer(updates);
    await wait();
    expect(installer.downloads, 0);

    updates.automatic.value = false;
    await wait();
    final (_, again, second) = await start(_Quiet());
    expect(again.automatic.value, isFalse);
    offer(again);
    await wait();
    expect(second.downloads, 0);
  });
}
