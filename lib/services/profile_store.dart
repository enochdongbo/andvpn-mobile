import 'package:flutter/foundation.dart';

import '../models/andvpn_models.dart';

enum ProfileSort { nameAsc, nameDesc, protocol, recent }

/// In-memory profiles (persist later — avoid extra deps this milestone).
class ProfileStore extends ChangeNotifier {
  String? _activeId;
  final List<AndVpnConfig> _profiles = [];
  ProfileSort sort = ProfileSort.nameAsc;

  /// Ping placeholders keyed by deviceId (real TCP later via platform channel).
  final Map<String, int?> pingMs = {};

  String? get activeId => _activeId;
  List<AndVpnConfig> get profiles => List.unmodifiable(_sorted());

  AndVpnConfig? get active {
    final id = _activeId;
    if (id == null) return null;
    for (final p in _profiles) {
      if (p.deviceId == id) return p;
    }
    return null;
  }

  List<AndVpnConfig> _sorted() {
    final list = List<AndVpnConfig>.from(_profiles);
    switch (sort) {
      case ProfileSort.nameAsc:
        list.sort((a, b) => a.displayLabel
            .toLowerCase()
            .compareTo(b.displayLabel.toLowerCase()));
        return list;
      case ProfileSort.nameDesc:
        list.sort((a, b) => b.displayLabel
            .toLowerCase()
            .compareTo(a.displayLabel.toLowerCase()));
        return list;
      case ProfileSort.protocol:
        list.sort((a, b) => a.activeProtocol
            .toUpperCase()
            .compareTo(b.activeProtocol.toUpperCase()));
        return list;
      case ProfileSort.recent:
        // Stub: insertion order (newest last → reverse).
        return list.reversed.toList();
    }
  }

  void setSort(ProfileSort next) {
    if (sort == next) return;
    sort = next;
    notifyListeners();
  }

  void upsert(AndVpnConfig config, {bool makeActive = true}) {
    final i = _profiles.indexWhere((p) => p.deviceId == config.deviceId);
    if (i >= 0) {
      _profiles[i] = config;
    } else {
      _profiles.add(config);
    }
    if (makeActive) _activeId = config.deviceId;
    notifyListeners();
  }

  void select(String id) {
    if (_profiles.any((p) => p.deviceId == id)) {
      _activeId = id;
      notifyListeners();
    }
  }

  void remove(String id) {
    _profiles.removeWhere((p) => p.deviceId == id);
    pingMs.remove(id);
    if (_activeId == id) {
      _activeId = _profiles.isEmpty ? null : _profiles.first.deviceId;
    }
    notifyListeners();
  }

  void rename(String id, String name) {
    final i = _profiles.indexWhere((p) => p.deviceId == id);
    if (i < 0) return;
    _profiles[i] = _profiles[i].copyWith(deviceName: name.trim());
    notifyListeners();
  }

  /// Placeholder latency — real probe needs platform sockets (desktop has Tauri).
  Future<void> pingAllPlaceholder() async {
    for (final p in _profiles) {
      pingMs[p.deviceId] = null; // unknown until native ping lands
    }
    notifyListeners();
  }
}
