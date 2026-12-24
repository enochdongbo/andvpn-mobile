import 'dart:async';
import 'dart:io';

import 'update_checker.dart';
import 'update_installer.dart';
import 'update_platform.dart';

/// Updates with no tap where the phone allows it: the new version is fetched on
/// Wi-Fi and installed once the app has been out of sight for a while. The
/// system refuses while a VPN is connected, and the banner stays for a tap.
class AutoUpdate {
  AutoUpdate({
    required this.updates,
    required this.installer,
    required this.quiet,
    required Future<String?> Function() dataDir,
    this.delay = const Duration(seconds: 60),
  }) : _dataDir = dataDir;

  final UpdateChecker updates;
  final UpdateInstaller installer;
  final QuietUpdates quiet;
  final Duration delay;
  final Future<String?> Function() _dataDir;

  String? _ready;
  String? _tried;
  Timer? _timer;

  Future<File?> _offFile() async {
    final dir = await _dataDir();
    return dir == null ? null : File('$dir/auto_update_off');
  }

  Future<void> start() async {
    try {
      final off = await _offFile();
      if (off != null && await off.exists()) updates.automatic.value = false;
    } catch (_) {
      // Unreadable: stay with the default.
    }
    updates.automatic.addListener(_save);
    updates.addListener(_changed);
    _changed();
  }

  Future<void> _save() async {
    final off = await _offFile();
    if (off == null) return;
    if (updates.automatic.value) {
      if (await off.exists()) await off.delete();
      _changed();
    } else {
      _timer?.cancel();
      await off.writeAsString('');
    }
  }

  void _changed() {
    if (updates.phase == UpdatePhase.checking) _tried = null;
    if (updates.phase != UpdatePhase.available) return;
    if (!updates.automatic.value || _tried == updates.remoteVersion) return;
    _tried = updates.remoteVersion;
    unawaited(_fetch());
  }

  Future<void> _fetch() async {
    try {
      if (!await quiet.unmetered()) return;
      _ready = await installer.download(
        version: updates.remoteVersion,
        assets: updates.apkAssets,
      );
    } catch (_) {
      // The banner still offers it.
    }
  }

  /// The app left the screen. The wait keeps a file picker or a permission
  /// screen from being mistaken for the person leaving.
  void appHidden() {
    _timer?.cancel();
    final path = _ready;
    if (path == null || !updates.automatic.value) return;
    _timer = Timer(delay, () async {
      try {
        await quiet.installQuietly(path);
      } catch (_) {
        // The banner still offers it.
      }
    });
  }

  void appShown() => _timer?.cancel();

  void dispose() {
    _timer?.cancel();
    updates.automatic.removeListener(_save);
    updates.removeListener(_changed);
  }
}
