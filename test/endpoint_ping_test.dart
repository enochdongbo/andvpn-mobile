import 'package:andvpn_mobile/services/endpoint_ping.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tcpPing rejects empty host and loopback', () async {
    expect((await tcpPing('', 443)).ok, isFalse);
    expect((await tcpPing('127.0.0.1', 443)).ok, isFalse);
    expect((await tcpPing('localhost', 80)).ok, isFalse);
  });

  test('probeTarget prefers endpoint and defaults port', () {
    final t = probeTarget(endpoint: 'vs.example.com', port: 0);
    expect(t?.host, 'vs.example.com');
    expect(t?.port, 443);

    final f = probeTarget(
      endpoint: '',
      port: 8443,
      fallbackEndpoint: 'fallback.example.com',
    );
    expect(f?.host, 'fallback.example.com');
    expect(f?.port, 8443);
  });

  test('httpPing rejects loopback', () async {
    final r = await httpPing('http://127.0.0.1/');
    expect(r.ok, isFalse);
  });
}
