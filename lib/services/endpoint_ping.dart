import 'dart:async';
import 'dart:io';

/// Lean TCP / HTTP latency probes (no extra packages — `dart:io` only).
///
/// TCP: connect handshake time to `host:port`.
/// HTTP: GET round-trip (2xx/3xx counted as ok).

class PingResult {
  const PingResult({
    required this.ok,
    this.latencyMs,
    required this.message,
  });

  final bool ok;
  final int? latencyMs;
  final String message;
}

bool _isLoopback(String host) {
  final h = host.trim().toLowerCase().replaceAll(RegExp(r'^\[|\]$'), '');
  return h == 'localhost' ||
      h == '127.0.0.1' ||
      h == '::1' ||
      h.startsWith('127.');
}

int _clampTimeoutMs(int ms) {
  if (ms < 500) return 500;
  if (ms > 15000) return 15000;
  return ms;
}

/// Measure TCP connect time to [host]:[port].
Future<PingResult> tcpPing(
  String host,
  int port, {
  int timeoutMs = 3000,
}) async {
  final h = host.trim();
  if (h.isEmpty) {
    return const PingResult(ok: false, message: 'Missing host.');
  }
  if (_isLoopback(h)) {
    return const PingResult(
      ok: false,
      message: 'Loopback targets are not probed.',
    );
  }
  if (port <= 0 || port > 65535) {
    return const PingResult(ok: false, message: 'Invalid port.');
  }

  final timeout = Duration(milliseconds: _clampTimeoutMs(timeoutMs));
  final sw = Stopwatch()..start();
  try {
    final socket = await Socket.connect(h, port, timeout: timeout);
    sw.stop();
    await socket.close();
    final ms = sw.elapsedMilliseconds;
    return PingResult(ok: true, latencyMs: ms, message: '${ms}ms');
  } on SocketException catch (e) {
    return PingResult(ok: false, message: e.message);
  } on HandshakeException catch (e) {
    return PingResult(ok: false, message: e.message);
  } on TimeoutException {
    return const PingResult(ok: false, message: 'Timed out.');
  } catch (e) {
    return PingResult(ok: false, message: e.toString());
  }
}

/// Measure HTTP(S) GET round-trip. Bare hosts become `https://…`.
Future<PingResult> httpPing(
  String target, {
  int timeoutMs = 3000,
}) async {
  final raw = target.trim();
  if (raw.isEmpty) {
    return const PingResult(ok: false, message: 'Missing URL.');
  }
  final url = (raw.startsWith('http://') || raw.startsWith('https://'))
      ? raw
      : 'https://$raw';

  final uri = Uri.tryParse(url);
  if (uri == null || uri.host.isEmpty) {
    return const PingResult(ok: false, message: 'Bad URL.');
  }
  if (_isLoopback(uri.host)) {
    return const PingResult(
      ok: false,
      message: 'Loopback targets are not probed.',
    );
  }

  final client = HttpClient()
    ..connectionTimeout = Duration(milliseconds: _clampTimeoutMs(timeoutMs))
    ..idleTimeout = Duration(milliseconds: _clampTimeoutMs(timeoutMs));
  final sw = Stopwatch()..start();
  try {
    final req = await client.getUrl(uri);
    req.followRedirects = true;
    req.headers.set(HttpHeaders.userAgentHeader, 'AndVPN-Mobile-Ping/0.1');
    final res = await req.close().timeout(
          Duration(milliseconds: _clampTimeoutMs(timeoutMs)),
        );
    await res.drain<void>();
    sw.stop();
    final ms = sw.elapsedMilliseconds;
    final ok = res.statusCode >= 200 && res.statusCode < 400;
    return PingResult(
      ok: ok,
      latencyMs: ok ? ms : null,
      message: ok ? '${ms}ms' : 'HTTP ${res.statusCode}',
    );
  } on SocketException catch (e) {
    return PingResult(ok: false, message: e.message);
  } on TimeoutException {
    return const PingResult(ok: false, message: 'Timed out.');
  } catch (e) {
    return PingResult(ok: false, message: e.toString());
  } finally {
    client.close(force: true);
  }
}

/// "example.com:443" as its two parts. A bare IPv6 address is left alone.
({String host, int? port}) splitHostPort(String address) {
  final m =
      RegExp(r'^(\[[^\]]*\]|[^:]*):(\d{1,5})$').firstMatch(address.trim());
  if (m == null) return (host: address.trim(), port: null);
  return (host: m.group(1)!, port: int.parse(m.group(2)!));
}

/// Prefer preferred-protocol endpoint:port from a config-like map of fields.
({String host, int port})? probeTarget({
  required String? endpoint,
  required int? port,
  String? fallbackEndpoint,
}) {
  var host = (endpoint ?? '').trim().isNotEmpty
      ? endpoint!.trim()
      : (fallbackEndpoint ?? '').trim();
  if (host.isEmpty) return null;
  // Some files write the port into the address as well ("example.com:443").
  final inline = splitHostPort(host);
  host = inline.host;
  final p = (port != null && port > 0) ? port : (inline.port ?? 443);
  return (host: host, port: p);
}
