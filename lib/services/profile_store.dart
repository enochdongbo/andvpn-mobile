import 'package:flutter/foundation.dart';

import '../models/andvpn_models.dart';
import 'endpoint_ping.dart';
import 'profile_disk.dart';

enum ProfileSort { nameAsc, nameDesc, protocol, recent, ping }

/// Profiles with lean disk persistence + TCP ping.
class ProfileStore extends ChangeNotifier {
  ProfileStore({ProfileDisk? disk}) : _disk = disk ?? ProfileDisk();

  final ProfileDisk _disk;
  String? _activeId;
  final List<AndVpnConfig> _profiles = [];
  ProfileSort sort = ProfileSort.nameAsc;
  bool _loaded = false;
  /// Live / connecting tunnel owned by Connect — Profiles uses for rename/switch guards.
  bool tunnelUp = false;

  /// Wired by Connect so Profiles can force-disconnect before switch/remove.
  Future<void> Function()? onForceDisconnect;

  /// Latency ms keyed by deviceId (`null` = unknown / failed).
  final Map<String, int?> pingMs = {};

  String? get activeId => _activeId;
  List<AndVpnConfig> get profiles => List.unmodifiable(_sorted());
  bool get isLoaded => _loaded;

  AndVpnConfig? get active {
    final id = _activeId;
    if (id == null) return null;
    for (final p in _profiles) {
      if (p.deviceId == id) return p;
    }
    return null;
  }

  void setTunnelUp(bool up) {
    if (tunnelUp == up) return;
    tunnelUp = up;
    notifyListeners();
  }

  Future<void> loadFromDisk() async {
    final data = await _disk.load();
    _profiles
      ..clear()
      ..addAll(data.profiles);
    _activeId = data.activeId;
    if (_activeId != null &&
        !_profiles.any((p) => p.deviceId == _activeId)) {
      _activeId = _profiles.isEmpty ? null : _profiles.first.deviceId;
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist() => _disk.save(
        profiles: List<AndVpnConfig>.from(_profiles),
        activeId: _activeId,
      );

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
        return list.reversed.toList();
      case ProfileSort.ping:
        list.sort((a, b) {
          final pa = pingMs[a.deviceId];
          final pb = pingMs[b.deviceId];
          if (pa == null && pb == null) return 0;
          if (pa == null) return 1;
          if (pb == null) return -1;
          return pa.compareTo(pb);
        });
        return list;
    }
  }

  void setSort(ProfileSort next) {
    if (sort == next) return;
    sort = next;
    notifyListeners();
  }

  Future<void> upsert(AndVpnConfig config, {bool makeActive = true}) async {
    final i = _profiles.indexWhere((p) => p.deviceId == config.deviceId);
    if (i >= 0) {
      _profiles[i] = config;
    } else {
      _profiles.add(config);
    }
    if (makeActive) _activeId = config.deviceId;
    notifyListeners();
    await _persist();
  }

  Future<void> select(String id) async {
    if (_profiles.any((p) => p.deviceId == id)) {
      _activeId = id;
      notifyListeners();
      await _persist();
    }
  }

  Future<void> remove(String id) async {
    _profiles.removeWhere((p) => p.deviceId == id);
    pingMs.remove(id);
    if (_activeId == id) {
      _activeId = _profiles.isEmpty ? null : _profiles.first.deviceId;
    }
    notifyListeners();
    await _persist();
  }

  Future<void> rename(String id, String name) async {
    final i = _profiles.indexWhere((p) => p.deviceId == id);
    if (i < 0) return;
    _profiles[i] = _profiles[i].copyWith(deviceName: name.trim());
    notifyListeners();
    await _persist();
  }

  /// Switch active protocol on a profile (Connect protocol picker).
  Future<void> setActiveProtocol(String id, String protocol) async {
    final i = _profiles.indexWhere((p) => p.deviceId == id);
    if (i < 0) return;
    final next = protocol.trim().toUpperCase();
    if (next.isEmpty) return;
    _profiles[i] = _profiles[i].copyWith(activeProtocol: next);
    notifyListeners();
    await _persist();
  }

  /// Mark which server is "current" on the active profile (Servers tab).
  Future<void> selectServer(String profileId, String serverId) async {
    final i = _profiles.indexWhere((p) => p.deviceId == profileId);
    if (i < 0) return;
    final p = _profiles[i];
    final servers = p.servers
        .map(
          (s) => AndVpnServerInfo(
            id: s.id,
            name: s.name,
            location: s.location,
            region: s.region,
            flag: s.flag,
            endpoint: s.endpoint,
            load: s.load,
            protocols: s.protocols,
            isCurrent: s.id == serverId,
          ),
        )
        .toList();
    _profiles[i] = AndVpnConfig(
      version: p.version,
      deviceId: p.deviceId,
      deviceName: p.deviceName,
      ipAddress: p.ipAddress,
      createdAt: p.createdAt,
      expiresAt: p.expiresAt,
      activeProtocol: p.activeProtocol,
      protocols: p.protocols,
      servers: servers,
      connection: p.connection,
    );
    notifyListeners();
    await _persist();
  }

  /// Real TCP connect probe to preferred protocol endpoint (dart:io).
  Future<void> pingAll() async {
    for (final p in _profiles) {
      final entry = p.preferredProtocol;
      String? fallback;
      for (final s in p.servers) {
        if (s.isCurrent && (s.endpoint ?? '').trim().isNotEmpty) {
          fallback = s.endpoint;
          break;
        }
      }
      fallback ??= p.servers.isNotEmpty ? p.servers.first.endpoint : null;
      final target = probeTarget(
        endpoint: entry?.endpoint,
        port: entry?.port,
        fallbackEndpoint: fallback,
      );
      if (target == null) {
        pingMs[p.deviceId] = null;
        continue;
      }
      final result = await tcpPing(target.host, target.port);
      pingMs[p.deviceId] = result.ok ? result.latencyMs : null;
    }
    notifyListeners();
  }

  /// @deprecated Use [pingAll].
  Future<void> pingAllPlaceholder() => pingAll();
}
