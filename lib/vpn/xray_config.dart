import 'dart:convert';
import 'dart:io';

/// Turns a VMess or VLESS share link into an Xray configuration for iOS, where
/// the tunnel extension takes ready-made JSON. Android builds the same thing in
/// `XrayProfileParser.kt` and `XrayConfigBuilder.kt`; keep them in step.
String buildXrayConfig(String profile, {String dnsServer = '1.1.1.1'}) {
  final link = profile.split('\n').map((line) => line.trim()).firstWhere(
        (line) =>
            line.toLowerCase().startsWith('vmess://') ||
            line.toLowerCase().startsWith('vless://'),
        orElse: () => throw const FormatException(
          'Import a V2Ray profile with a VMess or VLESS link.',
        ),
      );
  final server =
      link.toLowerCase().startsWith('vmess://') ? _vmess(link) : _vless(link);
  return jsonEncode({
    'log': {'loglevel': 'warning'},
    // The server has no IPv6, yet the tunnel accepts an IPv6 connection at
    // once, so apps would wait on it. Names get IPv4 answers only.
    'dns': {
      'servers': ['tcp://$dnsServer'],
      'queryStrategy': 'UseIPv4',
    },
    'inbounds': [
      {
        'tag': 'tun',
        'protocol': 'tun',
        'settings': {'name': 'utun', 'MTU': 1500, 'userLevel': 8},
        'sniffing': {
          'enabled': true,
          'destOverride': ['http', 'tls'],
        },
      },
    ],
    'outbounds': [
      server,
      {'tag': 'dns-out', 'protocol': 'dns'},
    ],
    'routing': {
      'domainStrategy': 'AsIs',
      'rules': [
        {
          'type': 'field',
          'inboundTag': ['tun'],
          'port': '53',
          'outboundTag': 'dns-out',
        },
        {'type': 'field', 'outboundTag': 'proxy', 'network': 'tcp,udp'},
      ],
    },
  });
}

/// Finds the address of a server's name, or null.
typedef AddressLookup = Future<String?> Function(String host);

/// The first address the system gives, which also works on IPv6-only networks.
Future<String?> _lookup(String host) async {
  try {
    final found =
        await InternetAddress.lookup(host).timeout(const Duration(seconds: 8));
    return found.isEmpty ? null : found.first.address;
  } on Object {
    return null;
  }
}

/// Puts the server's address in place of its name before the tunnel starts.
/// Looked up later, from inside the tunnel, the name could only be answered
/// through that same server. The name stays wherever the server expects it.
Future<String> pinXrayAddress(String config,
    {AddressLookup lookup = _lookup}) async {
  final json = jsonDecode(config) as Map<String, dynamic>;
  final proxy = json['outbounds'][0] as Map<String, dynamic>;
  final server = proxy['settings']['vnext'][0] as Map<String, dynamic>;
  final host = server['address'] as String;
  if (InternetAddress.tryParse(host) != null) return config;
  final address = await lookup(host);
  if (address == null) return config;
  server['address'] = address;
  final stream = proxy['streamSettings'] as Map<String, dynamic>;
  final tls = stream['${stream['security']}Settings'] as Map<String, dynamic>?;
  if (tls != null && '${tls['serverName'] ?? ''}'.isEmpty) {
    tls['serverName'] = host;
  }
  final ws = stream['wsSettings'] as Map<String, dynamic>?;
  if (ws != null) {
    final headers = ws['headers'] as Map<String, dynamic>;
    headers.putIfAbsent('Host', () => host);
  }
  return jsonEncode(json);
}

/// The server a configuration from [buildXrayConfig] connects to.
({String host, int port}) xrayServer(String config) {
  final server = jsonDecode(config)['outbounds'][0]['settings']['vnext'][0];
  return (host: server['address'] as String, port: server['port'] as int);
}

Map<String, dynamic> _vmess(String link) {
  final Map<String, dynamic> json;
  try {
    var body = link.substring('vmess://'.length).split('#').first.trim();
    body = body.replaceAll('-', '+').replaceAll('_', '/');
    json = jsonDecode(utf8.decode(base64.decode(base64.normalize(body))))
        as Map<String, dynamic>;
  } catch (_) {
    throw const FormatException('Invalid VMess share link.');
  }
  String text(String key) => '${json[key] ?? ''}'.trim();
  final address = text('add');
  final id = text('id');
  final port = int.tryParse(text('port')) ?? 0;
  if (address.isEmpty || id.isEmpty || port < 1 || port > 65535) {
    throw const FormatException(
      'VMess profile is missing a valid server or user.',
    );
  }
  return _outbound(
    protocol: 'vmess',
    address: address,
    port: port,
    user: {
      'id': id,
      'level': 8,
      'alterId': int.tryParse(text('aid')) ?? 0,
      'security': _or(text('scy'), 'auto'),
    },
    network: text('net'),
    security: text('tls'),
    serverName: _or(text('sni'), _or(text('host'), address)),
    host: text('host'),
    path: text('path'),
    fingerprint: text('fp'),
    serviceName: _or(text('serviceName'), text('path')),
  );
}

Map<String, dynamic> _vless(String link) {
  final uri = Uri.tryParse(link);
  final query = uri?.queryParameters ?? const <String, String>{};
  String text(String key) => query[key]?.trim() ?? '';
  final id = uri == null ? '' : Uri.decodeComponent(uri.userInfo).trim();
  if (uri == null || uri.host.isEmpty || id.isEmpty || uri.port < 1) {
    throw const FormatException(
      'VLESS profile is missing a valid server or user.',
    );
  }
  if (_or(text('encryption'), 'none') != 'none') {
    throw const FormatException('Unsupported VLESS encryption setting.');
  }
  if (text('security') == 'reality' && text('pbk').isEmpty) {
    throw const FormatException(
      'VLESS Reality profile is missing its public key.',
    );
  }
  return _outbound(
    protocol: 'vless',
    address: uri.host,
    port: uri.port,
    user: {
      'id': id,
      'level': 8,
      'encryption': 'none',
      if (text('flow').isNotEmpty) 'flow': text('flow'),
    },
    network: text('type'),
    security: text('security'),
    serverName: _or(text('sni'), _or(text('host'), uri.host)),
    host: text('host'),
    path: text('path'),
    fingerprint: text('fp'),
    serviceName: _or(text('serviceName'), text('path')),
    publicKey: text('pbk'),
    shortId: text('sid'),
    spiderX: text('spx'),
  );
}

Map<String, dynamic> _outbound({
  required String protocol,
  required String address,
  required int port,
  required Map<String, dynamic> user,
  required String network,
  required String security,
  required String serverName,
  required String host,
  required String path,
  required String fingerprint,
  required String serviceName,
  String publicKey = '',
  String shortId = '',
  String spiderX = '',
}) {
  final transport = switch (network.toLowerCase()) {
    '' || 'tcp' => 'tcp',
    'ws' || 'websocket' => 'ws',
    'grpc' => 'grpc',
    final other => throw FormatException(
        'Unsupported V2Ray transport: $other.',
      ),
  };
  final mode = switch (security.toLowerCase()) {
    '' || 'none' => 'none',
    'tls' => 'tls',
    'reality' => 'reality',
    _ => throw const FormatException('Unsupported V2Ray security mode.'),
  };
  return {
    'tag': 'proxy',
    'protocol': protocol,
    'settings': {
      'vnext': [
        {
          'address': address,
          'port': port,
          'users': [user],
        },
      ],
    },
    'streamSettings': {
      'network': transport,
      if (mode != 'none') 'security': mode,
      if (mode == 'tls')
        'tlsSettings': {
          'serverName': serverName,
          'allowInsecure': false,
          if (fingerprint.isNotEmpty) 'fingerprint': fingerprint,
        },
      if (mode == 'reality')
        'realitySettings': {
          'serverName': serverName,
          'fingerprint': _or(fingerprint, 'chrome'),
          'publicKey': publicKey,
          'shortId': shortId,
          'spiderX': spiderX,
        },
      if (transport == 'ws')
        'wsSettings': {
          'path': _or(path, '/'),
          'headers': {if (host.isNotEmpty) 'Host': host},
        },
      if (transport == 'grpc') 'grpcSettings': {'serviceName': serviceName},
    },
    'mux': {'enabled': false},
  };
}

String _or(String value, String fallback) => value.isEmpty ? fallback : value;
