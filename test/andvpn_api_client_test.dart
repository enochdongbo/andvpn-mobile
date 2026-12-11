import 'dart:convert';
import 'dart:io';

import 'package:andvpn_mobile/api/andvpn_api_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late HttpServer server;
  late AndVpnApiClient api;
  var statusCode = HttpStatus.ok;
  var responseBody = '{}';
  String? redirectLocation;

  setUp(() async {
    statusCode = HttpStatus.ok;
    responseBody = '{}';
    redirectLocation = null;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      request.response.statusCode = statusCode;
      request.response.headers.contentType = ContentType.json;
      if (redirectLocation case final location?) {
        request.response.headers.set(HttpHeaders.locationHeader, location);
      }
      request.response.write(responseBody);
      await request.response.close();
    });
    api = AndVpnApiClient(
      baseUrl: 'http://${server.address.host}:${server.port}/',
    );
  });

  tearDown(() async {
    api.close();
    await server.close(force: true);
  });

  test('listServers parses the public API protocol map and selects its first row',
      () async {
    responseBody = jsonEncode({
      'servers': [
        {
          'id': 'primary',
          'name': 'Primary Server',
          'location': 'Singapore',
          'region': 'asia-pacific',
          'endpoint': 'vs.andgroupco.com',
          'protocols': {
            'wireguard': {'udp': 51820, 'tcp': 51821},
            'openvpn': null,
            'v2ray': {'tcp': 443},
          },
          'load': 24,
          'flag': 'sg',
        },
        {
          'id': 'secondary',
          'name': 'Secondary Server',
          'location': 'Frankfurt',
          'region': 'europe',
          'endpoint': 'de.andgroupco.com',
          'protocols': ['OPENVPN'],
          'load': 42,
        },
      ],
    });

    final servers = await api.listServers();

    expect(servers, hasLength(2));
    expect(servers.first.protocols, ['WIREGUARD', 'V2RAY']);
    expect(servers.first.isCurrent, isTrue);
    expect(servers.last.protocols, ['OPENVPN']);
    expect(servers.last.isCurrent, isFalse);
  });

  test('listServers reports redirects instead of silently treating them as empty',
      () async {
    statusCode = HttpStatus.found;
    redirectLocation = 'https://example.com/sign-in';

    await expectLater(
      api.listServers(),
      throwsA(
        isA<AndVpnApiException>().having(
          (error) => error.message,
          'message',
          contains('redirected'),
        ),
      ),
    );
  });

  test('startSession explains a missing device without exposing its identifier',
      () async {
    statusCode = HttpStatus.notFound;
    responseBody = jsonEncode({
      'success': false,
      'error': 'Device not found: private-device-id',
    });

    await expectLater(
      api.startSession(
        deviceId: 'private-device-id',
        protocol: 'OPENVPN',
      ),
      throwsA(
        isA<AndVpnApiException>()
            .having(
              (error) => error.message,
              'message',
              contains('could not find this device'),
            )
            .having(
              (error) => error.message,
              'message',
              isNot(contains('private-device-id')),
            ),
      ),
    );
  });

  test('startSession keeps an unrecognized 404 as a generic API error',
      () async {
    statusCode = HttpStatus.notFound;
    responseBody = '<html>Not found</html>';

    await expectLater(
      api.startSession(deviceId: 'device-id', protocol: 'OPENVPN'),
      throwsA(
        isA<AndVpnApiException>().having(
          (error) => error.message,
          'message',
          'Session API returned HTTP 404',
        ),
      ),
    );
  });
}
