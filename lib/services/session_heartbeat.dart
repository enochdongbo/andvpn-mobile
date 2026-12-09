import 'dart:async';

import '../api/andvpn_api_client.dart';

/// Posts `/api/vpn/session/heartbeat` on an interval while a session is active.
///
/// Mirrors desktop `spawn_heartbeat`: minimum 15s cadence, best-effort posts,
/// cancelled on [stop].
class SessionHeartbeat {
  SessionHeartbeat(this._api);

  final AndVpnApiClient _api;
  Timer? _timer;
  String? _token;

  bool get isRunning => _timer != null && _token != null;

  /// Starts (or restarts) the loop. [intervalSecs] clamped to ≥ 15.
  void start(String sessionToken, {int intervalSecs = 60}) {
    stop();
    final token = sessionToken.trim();
    if (token.isEmpty) return;
    _token = token;
    final every = Duration(seconds: intervalSecs < 15 ? 15 : intervalSecs);
    _timer = Timer.periodic(every, (_) => _tick());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _token = null;
  }

  Future<void> _tick() async {
    final token = _token;
    if (token == null) return;
    try {
      await _api.heartbeat(token);
    } catch (_) {
      // Best-effort — desktop ignores heartbeat errors too.
    }
  }
}
