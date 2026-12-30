import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

/// The language and appearance the person chose, kept between launches.
/// Null language means "the same as the device".
class AppPrefs {
  AppPrefs(this._dataDir);

  final Future<String?> Function() _dataDir;

  Future<File?> _file() async {
    final dir = await _dataDir();
    return dir == null || dir.isEmpty ? null : File('$dir/app-prefs.json');
  }

  Future<({Locale? locale, ThemeMode theme})> load() async {
    try {
      final file = await _file();
      if (file != null && await file.exists()) {
        final json = jsonDecode(await file.readAsString()) as Map;
        final code = json['language'] as String?;
        return (
          locale: code == null ? null : Locale(code),
          theme: ThemeMode.values.asNameMap()[json['theme']] ?? ThemeMode.system,
        );
      }
    } on Object catch (error) {
      debugPrint('AndVPN preferences not read: $error');
    }
    return (locale: null, theme: ThemeMode.system);
  }

  Future<void> save(Locale? locale, ThemeMode theme) async {
    try {
      final file = await _file();
      await file?.writeAsString(
        jsonEncode({'language': locale?.languageCode, 'theme': theme.name}),
      );
    } on Object catch (error) {
      debugPrint('AndVPN preferences not saved: $error');
    }
  }
}
