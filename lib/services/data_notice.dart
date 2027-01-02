import 'dart:io';

import 'package:flutter/foundation.dart';

/// Whether the person has read what data the service uses. App stores want
/// this said on screen before a VPN is used (App Review 5.4).
class DataNoticeStore {
  DataNoticeStore(this._dataDir);

  final Future<String?> Function() _dataDir;

  Future<File?> _file() async {
    final dir = await _dataDir();
    return dir == null || dir.isEmpty ? null : File('$dir/data-notice-v1');
  }

  Future<bool> accepted() async {
    try {
      return await (await _file())?.exists() ?? false;
    } on Object catch (error) {
      debugPrint('AndVPN data notice not read: $error');
      return false;
    }
  }

  Future<void> accept() async {
    try {
      await (await _file())?.writeAsString('');
    } on Object catch (error) {
      debugPrint('AndVPN data notice not saved: $error');
    }
  }
}
