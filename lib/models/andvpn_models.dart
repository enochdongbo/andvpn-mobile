// Mirrors desktop / server AndVPN types (lean subset for mobile).

class AndVpnProtocolEntry {
  const AndVpnProtocolEntry({
    required this.protocol,
    required this.displayName,
    required this.config,
    required this.transport,
    required this.port,
    required this.endpoint,
    this.supportsQr = false,
    this.speedRating = 0,
    this.securityRating = 0,
    this.bestFor = const [],
    this.recommended,
  });

  final String protocol;
  final String displayName;
  final String config;
  final String transport;
  final int port;
  final String endpoint;
  final bool supportsQr;
  final int speedRating;
  final int securityRating;
  final List<String> bestFor;
  final bool? recommended;

  factory AndVpnProtocolEntry.fromJson(Map<String, dynamic> json) {
    return AndVpnProtocolEntry(
      protocol: (json['protocol'] as String?) ?? '',
      displayName: (json['displayName'] as String?) ?? '',
      config: (json['config'] as String?) ?? '',
      transport: (json['transport'] as String?) ?? '',
      port: (json['port'] as num?)?.toInt() ?? 0,
      endpoint: (json['endpoint'] as String?) ?? '',
      supportsQr: (json['supportsQR'] as bool?) ??
          (json['supportsQr'] as bool?) ??
          false,
      speedRating: (json['speedRating'] as num?)?.toInt() ?? 0,
      securityRating: (json['securityRating'] as num?)?.toInt() ?? 0,
      bestFor: (json['bestFor'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      recommended: json['recommended'] as bool?,
    );
  }

  Map<String, dynamic> toJson() => {
        'protocol': protocol,
        'displayName': displayName,
        'config': config,
        'transport': transport,
        'port': port,
        'endpoint': endpoint,
        'supportsQR': supportsQr,
        'speedRating': speedRating,
        'securityRating': securityRating,
        'bestFor': bestFor,
        if (recommended != null) 'recommended': recommended,
      };
}

class AndVpnServerInfo {
  const AndVpnServerInfo({
    required this.id,
    required this.name,
    required this.location,
    required this.region,
    required this.flag,
    this.endpoint,
    this.load = 0,
    this.protocols = const [],
    this.isCurrent = false,
  });

  final String id;
  final String name;
  final String location;
  final String region;
  final String flag;
  final String? endpoint;
  final int load;
  final List<String> protocols;
  final bool isCurrent;

  factory AndVpnServerInfo.fromJson(Map<String, dynamic> json) {
    final rawProtocols = json['protocols'];
    final protocols = switch (rawProtocols) {
      List<dynamic> values => values.map((value) => value.toString()).toList(),
      Map<dynamic, dynamic> values => values.entries
          .where((entry) => entry.value != null)
          .map((entry) => _serverProtocolName(entry.key.toString()))
          .toList(),
      _ => const <String>[],
    };

    return AndVpnServerInfo(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      location: (json['location'] as String?) ?? '',
      region: (json['region'] as String?) ?? '',
      flag: (json['flag'] as String?) ?? '',
      endpoint: json['endpoint'] as String?,
      load: (json['load'] as num?)?.toInt() ?? 0,
      protocols: protocols,
      isCurrent: (json['isCurrent'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'location': location,
        'region': region,
        'flag': flag,
        'endpoint': endpoint,
        'load': load,
        'protocols': protocols,
        'isCurrent': isCurrent,
      };
}

String _serverProtocolName(String value) {
  switch (value.toLowerCase()) {
      case 'wireguard':
        return 'WIREGUARD';
      case 'openvpn':
        return 'OPENVPN';
      case 'ipsec':
      case 'ikev2':
        return 'IPSEC';
      case 'softether':
        return 'SOFTETHER';
      case 'openconnect':
        return 'OPENCONNECT';
      case 'v2ray':
        return 'V2RAY';
      default:
        return value.toUpperCase();
  }
}

class AndVpnConnectionMeta {
  const AndVpnConnectionMeta({
    required this.sessionEndpoint,
    this.heartbeatInterval = 60,
    required this.clientType,
    this.fetchUrl,
    this.fetchToken,
  });

  final String sessionEndpoint;
  final int heartbeatInterval;
  final String clientType;
  final String? fetchUrl;
  final String? fetchToken;

  factory AndVpnConnectionMeta.fromJson(Map<String, dynamic> json) {
    return AndVpnConnectionMeta(
      sessionEndpoint: (json['sessionEndpoint'] as String?) ?? '',
      heartbeatInterval: (json['heartbeatInterval'] as num?)?.toInt() ?? 60,
      clientType: (json['clientType'] as String?) ?? 'andvpn-mobile',
      fetchUrl: json['fetchUrl'] as String?,
      fetchToken: json['fetchToken'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'sessionEndpoint': sessionEndpoint,
        'heartbeatInterval': heartbeatInterval,
        'clientType': clientType,
        if (fetchUrl != null) 'fetchUrl': fetchUrl,
        if (fetchToken != null) 'fetchToken': fetchToken,
      };

  AndVpnConnectionMeta copyWith({
    String? sessionEndpoint,
    int? heartbeatInterval,
    String? clientType,
    String? fetchUrl,
    String? fetchToken,
  }) {
    return AndVpnConnectionMeta(
      sessionEndpoint: sessionEndpoint ?? this.sessionEndpoint,
      heartbeatInterval: heartbeatInterval ?? this.heartbeatInterval,
      clientType: clientType ?? this.clientType,
      fetchUrl: fetchUrl ?? this.fetchUrl,
      fetchToken: fetchToken ?? this.fetchToken,
    );
  }
}

class AndVpnConfig {
  const AndVpnConfig({
    required this.version,
    required this.deviceId,
    required this.deviceName,
    required this.ipAddress,
    this.createdAt,
    this.expiresAt,
    required this.activeProtocol,
    required this.protocols,
    this.servers = const [],
    required this.connection,
  });

  final int version;
  final String deviceId;
  final String deviceName;
  final String ipAddress;
  final String? createdAt;
  final String? expiresAt;
  final String activeProtocol;
  final List<AndVpnProtocolEntry> protocols;
  final List<AndVpnServerInfo> servers;
  final AndVpnConnectionMeta connection;

  String get id => deviceId;

  /// True for a profile issued by AndVPN's site, not an imported file.
  bool get fromAndVpn => (connection.fetchUrl ?? '').trim().isNotEmpty;

  String get displayLabel {
    final name = deviceName.trim();
    if (name.isNotEmpty) return name;
    final id = deviceId.trim();
    if (id.length <= 10) return id;
    return '${id.substring(0, 8)}…';
  }

  List<String> get protocolIds =>
      protocols.map((p) => p.protocol.toUpperCase()).toList();

  /// Prefer activeProtocol match, else V2RAY, else first entry.
  AndVpnProtocolEntry? get preferredProtocol {
    if (protocols.isEmpty) return null;
    final active = activeProtocol.trim().toUpperCase();
    if (active.isNotEmpty) {
      for (final p in protocols) {
        if (p.protocol.toUpperCase() == active) return p;
      }
    }
    for (final p in protocols) {
      if (p.protocol.toUpperCase() == 'V2RAY') return p;
    }
    return protocols.first;
  }

  factory AndVpnConfig.fromJson(Map<String, dynamic> json) {
    return AndVpnConfig(
      version: (json['version'] as num?)?.toInt() ?? 1,
      deviceId: (json['deviceId'] as String?) ?? '',
      deviceName: (json['deviceName'] as String?) ?? '',
      ipAddress: (json['ipAddress'] as String?) ?? '',
      createdAt: json['createdAt'] as String?,
      expiresAt: json['expiresAt'] as String?,
      activeProtocol: (json['activeProtocol'] as String?) ?? '',
      protocols: (json['protocols'] as List<dynamic>?)
              ?.whereType<Map>()
              .map((e) => AndVpnProtocolEntry.fromJson(
                    Map<String, dynamic>.from(e),
                  ))
              .toList() ??
          const [],
      servers: (json['servers'] as List<dynamic>?)
              ?.whereType<Map>()
              .map((e) =>
                  AndVpnServerInfo.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          const [],
      connection: AndVpnConnectionMeta.fromJson(
        Map<String, dynamic>.from(
          (json['connection'] as Map?) ?? const <String, dynamic>{},
        ),
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        'version': version,
        'deviceId': deviceId,
        'deviceName': deviceName,
        'ipAddress': ipAddress,
        if (createdAt != null) 'createdAt': createdAt,
        if (expiresAt != null) 'expiresAt': expiresAt,
        'activeProtocol': activeProtocol,
        'protocols': protocols.map((p) => p.toJson()).toList(),
        'servers': servers.map((s) => s.toJson()).toList(),
        'connection': connection.toJson(),
      };

  AndVpnConfig copyWith({
    String? deviceName,
    String? activeProtocol,
    List<AndVpnProtocolEntry>? protocols,
    AndVpnConnectionMeta? connection,
  }) {
    return AndVpnConfig(
      version: version,
      deviceId: deviceId,
      deviceName: deviceName ?? this.deviceName,
      ipAddress: ipAddress,
      createdAt: createdAt,
      expiresAt: expiresAt,
      activeProtocol: activeProtocol ?? this.activeProtocol,
      protocols: protocols ?? this.protocols,
      servers: servers,
      connection: connection ?? this.connection,
    );
  }
}

/// v2 dashboard manifest — hydrate via fetchUrl + fetchToken.
class AndVpnManifest {
  const AndVpnManifest({
    required this.version,
    required this.format,
    required this.deviceId,
    required this.deviceName,
    required this.ipAddress,
    this.createdAt,
    this.expiresAt,
    required this.activeProtocol,
    this.availableProtocols = const [],
    this.servers = const [],
    required this.fetchUrl,
    required this.fetchToken,
    this.fetchTokenExpires,
    required this.sessionEndpoint,
    this.heartbeatInterval = 60,
    required this.clientType,
  });

  final int version;
  final String format;
  final String deviceId;
  final String deviceName;
  final String ipAddress;
  final String? createdAt;
  final String? expiresAt;
  final String activeProtocol;
  final List<String> availableProtocols;
  final List<AndVpnServerInfo> servers;
  final String fetchUrl;
  final String fetchToken;
  final String? fetchTokenExpires;
  final String sessionEndpoint;
  final int heartbeatInterval;
  final String clientType;

  factory AndVpnManifest.fromJson(Map<String, dynamic> json) {
    final connection =
        Map<String, dynamic>.from((json['connection'] as Map?) ?? const {});
    return AndVpnManifest(
      version: (json['version'] as num?)?.toInt() ?? 2,
      format: (json['format'] as String?) ?? 'andvpn-manifest',
      deviceId: (json['deviceId'] as String?) ?? '',
      deviceName: (json['deviceName'] as String?) ?? '',
      ipAddress: (json['ipAddress'] as String?) ?? '',
      createdAt: json['createdAt'] as String?,
      expiresAt: json['expiresAt'] as String?,
      activeProtocol: (json['activeProtocol'] as String?) ?? '',
      availableProtocols: (json['availableProtocols'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      servers: (json['servers'] as List<dynamic>?)
              ?.whereType<Map>()
              .map((e) =>
                  AndVpnServerInfo.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          const [],
      fetchUrl: (connection['fetchUrl'] as String?) ?? '',
      fetchToken: (connection['fetchToken'] as String?) ?? '',
      fetchTokenExpires: connection['fetchTokenExpires'] as String?,
      sessionEndpoint: (connection['sessionEndpoint'] as String?) ?? '',
      heartbeatInterval:
          (connection['heartbeatInterval'] as num?)?.toInt() ?? 60,
      clientType: (connection['clientType'] as String?) ?? 'andvpn-mobile',
    );
  }
}

class SessionStartResult {
  const SessionStartResult({required this.sessionToken});
  final String sessionToken;
}
