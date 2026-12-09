import 'dart:convert';
import 'dart:io';

import '../models/andvpn_models.dart';
import '../vpn/vpn_platform.dart';

/// Lean on-disk profile persistence (single JSON file, no extra packages).
///
/// Path: `<app files dir>/profiles.json` via MethodChannel `getDataDir`.
/// When the channel is missing (unit tests / desktop host), [load]/[save] no-op.
class ProfileDisk {
  ProfileDisk({VpnPlatform? platform, String? overrideDir})
      : _platform = platform ?? VpnPlatform(),
        _overrideDir = overrideDir;

  final VpnPlatform _platform;
  final String? _overrideDir;

  static const fileName = 'profiles.json';

  Future<Directory?> _dir() async {
    final override = _overrideDir;
    if (override != null && override.isNotEmpty) {
      final d = Directory(override);
      if (!await d.exists()) await d.create(recursive: true);
      return d;
    }
    final path = await _platform.getDataDir();
    if (path == null || path.isEmpty) return null;
    final d = Directory(path);
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  Future<File?> _file() async {
    final dir = await _dir();
    if (dir == null) return null;
    return File('${dir.path}${Platform.pathSeparator}$fileName');
  }

  /// Returns profiles + optional active deviceId.
  Future<({List<AndVpnConfig> profiles, String? activeId})> load() async {
    try {
      final file = await _file();
      if (file == null || !await file.exists()) {
        return (profiles: <AndVpnConfig>[], activeId: null);
      }
      final text = await file.readAsString();
      if (text.trim().isEmpty) {
        return (profiles: <AndVpnConfig>[], activeId: null);
      }
      final decoded = jsonDecode(text);
      if (decoded is! Map) {
        return (profiles: <AndVpnConfig>[], activeId: null);
      }
      final map = Map<String, dynamic>.from(decoded);
      final activeId = map['activeId'] as String?;
      final list = (map['profiles'] as List<dynamic>?)
              ?.whereType<Map>()
              .map((e) => AndVpnConfig.fromJson(Map<String, dynamic>.from(e)))
              .where((p) => p.deviceId.isNotEmpty)
              .toList() ??
          <AndVpnConfig>[];
      return (profiles: list, activeId: activeId);
    } catch (_) {
      return (profiles: <AndVpnConfig>[], activeId: null);
    }
  }

  Future<void> save({
    required List<AndVpnConfig> profiles,
    String? activeId,
  }) async {
    try {
      final file = await _file();
      if (file == null) return;
      final payload = <String, dynamic>{
        'version': 1,
        if (activeId != null) 'activeId': activeId,
        'profiles': profiles.map((p) => p.toJson()).toList(),
      };
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(payload),
        flush: true,
      );
    } catch (_) {
      // Best-effort — keep UI usable if disk fails.
    }
  }
}
