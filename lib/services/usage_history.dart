import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../vpn/vpn_platform.dart';

enum UsagePeriod { day, week, month, all }

/// Data moved in one bar of the chart: an hour, a day, a month or a year.
class UsageBar {
  const UsageBar(this.start, this.received, this.sent);

  final DateTime start;
  final int received;
  final int sent;

  int get total => received + sent;
}

/// Data used per profile, counted by this app and kept on this device only.
///
/// The tunnel reports running totals for one connection. Each reading adds what
/// is new since the last one to the current hour and day. Nothing is estimated:
/// traffic the app never saw a reading for is missing, not guessed.
class UsageHistory extends ChangeNotifier {
  UsageHistory({
    VpnPlatform? platform,
    String? overrideDir,
    DateTime Function()? now,
  })  : _platform = platform ?? VpnPlatform(),
        _overrideDir = overrideDir,
        _now = now ?? DateTime.now;

  static const fileName = 'usage_history.json';
  static const _saveEvery = Duration(seconds: 20);

  final VpnPlatform _platform;
  final String? _overrideDir;
  final DateTime Function() _now;

  /// profile -> "2026-12-24" or "2026-12-24T13" -> [received, sent]
  Map<String, Map<String, List<int>>> _days = {};
  Map<String, Map<String, List<int>>> _hours = {};

  int _lastReceived = 0;
  int _lastSent = 0;
  DateTime? _savedAt;

  /// Call when a connection starts: its totals count from zero.
  void begin() {
    _lastReceived = 0;
    _lastSent = 0;
  }

  /// Adds a reading of the current connection's totals.
  void record(String profileId, {required int received, required int sent}) {
    if (profileId.isEmpty || received < 0 || sent < 0) return;
    // A smaller total means the engine started counting again.
    final restarted = received < _lastReceived || sent < _lastSent;
    final newReceived = restarted ? received : received - _lastReceived;
    final newSent = restarted ? sent : sent - _lastSent;
    _lastReceived = received;
    _lastSent = sent;
    if (newReceived == 0 && newSent == 0) return;

    final now = _now();
    _add(_days, profileId, _dayKey(now), newReceived, newSent);
    _add(_hours, profileId, _hourKey(now), newReceived, newSent);
    notifyListeners();
    final saved = _savedAt;
    if (saved == null || now.difference(saved).abs() >= _saveEvery) {
      _savedAt = now;
      save();
    }
  }

  static void _add(
    Map<String, Map<String, List<int>>> store,
    String profileId,
    String key,
    int received,
    int sent,
  ) {
    final entry =
        store.putIfAbsent(profileId, () => {}).putIfAbsent(key, () => [0, 0]);
    entry[0] += received;
    entry[1] += sent;
  }

  /// The bars for a period, oldest first. Empty hours and days are included.
  List<UsageBar> bars(String profileId, UsagePeriod period) {
    final now = _now();
    final days = _days[profileId] ?? const <String, List<int>>{};
    final hours = _hours[profileId] ?? const <String, List<int>>{};
    UsageBar bar(DateTime start, List<int>? value) =>
        UsageBar(start, value?[0] ?? 0, value?[1] ?? 0);
    List<UsageBar> lastDays(int count) => [
          for (var i = count - 1; i >= 0; i--)
            () {
              final day = DateTime(now.year, now.month, now.day - i);
              return bar(day, days[_dayKey(day)]);
            }(),
        ];

    switch (period) {
      case UsagePeriod.day:
        return [
          for (var hour = 0; hour < 24; hour++)
            () {
              final start = DateTime(now.year, now.month, now.day, hour);
              return bar(start, hours[_hourKey(start)]);
            }(),
        ];
      case UsagePeriod.week:
        return lastDays(7);
      case UsagePeriod.month:
        return lastDays(30);
      case UsagePeriod.all:
        if (days.isEmpty) return const [];
        final first = DateTime.parse((days.keys.toList()..sort()).first);
        final months =
            (now.year - first.year) * 12 + now.month - first.month + 1;
        final byYear = months > 24;
        final sums = <DateTime, List<int>>{
          if (byYear)
            for (var y = first.year; y <= now.year; y++) DateTime(y): [0, 0]
          else
            for (var m = 0; m < months; m++)
              DateTime(first.year, first.month + m): [0, 0],
        };
        for (final MapEntry(:key, :value) in days.entries) {
          final day = DateTime.parse(key);
          final sum = sums.putIfAbsent(
            byYear ? DateTime(day.year) : DateTime(day.year, day.month),
            () => [0, 0],
          );
          sum[0] += value[0];
          sum[1] += value[1];
        }
        return [
          for (final start in sums.keys.toList()..sort())
            bar(start, sums[start]),
        ];
    }
  }

  static String _two(int value) => value.toString().padLeft(2, '0');
  static String _dayKey(DateTime t) =>
      '${t.year}-${_two(t.month)}-${_two(t.day)}';
  static String _hourKey(DateTime t) => '${_dayKey(t)}T${_two(t.hour)}';

  Future<File?> _file() async {
    final path = _overrideDir ?? await _platform.getDataDir();
    if (path == null || path.isEmpty) return null;
    await Directory(path).create(recursive: true);
    return File('$path${Platform.pathSeparator}$fileName');
  }

  Future<void> load() async {
    try {
      final file = await _file();
      if (file == null || !await file.exists()) return;
      final json = jsonDecode(await file.readAsString()) as Map;
      _days = _read(json['days']);
      _hours = _read(json['hours']);
      notifyListeners();
    } catch (error) {
      debugPrint('Usage history could not be read: $error');
    }
  }

  static Map<String, Map<String, List<int>>> _read(Object? json) => {
        for (final MapEntry(:key, :value) in (json as Map? ?? {}).entries)
          '$key': {
            for (final entry in (value as Map).entries)
              '${entry.key}': (entry.value as List).cast<int>().toList(),
          },
      };

  Future<void> save() async {
    // Hours are only drawn for today.
    final today = _dayKey(_now());
    for (final hours in _hours.values) {
      hours.removeWhere((key, _) => !key.startsWith(today));
    }
    final text = jsonEncode({'version': 1, 'days': _days, 'hours': _hours});
    try {
      await (await _file())?.writeAsString(text, flush: true);
    } catch (error) {
      debugPrint('Usage history could not be saved: $error');
    }
  }
}
