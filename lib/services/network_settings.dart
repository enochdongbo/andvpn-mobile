import 'dart:convert';
import 'dart:io';

import '../vpn/vpn_platform.dart';

/// Mobile mirror of desktop `networkSettings.ts` (V2Box-style prefs).
/// Persisted as `<dataDir>/network_settings.json` — no extra packages.
class NetworkSettingsStore {
  NetworkSettingsStore({VpnPlatform? platform, String? overrideDir})
      : _platform = platform ?? VpnPlatform(),
        _overrideDir = overrideDir;

  final VpnPlatform _platform;
  final String? _overrideDir;

  static const fileName = 'network_settings.json';

  NetworkSettings _cached = NetworkSettings.defaults();
  bool _loaded = false;

  NetworkSettings get current => _cached;
  bool get isLoaded => _loaded;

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

  Future<NetworkSettings> load() async {
    try {
      final file = await _file();
      if (file != null && await file.exists()) {
        final text = await file.readAsString();
        if (text.trim().isNotEmpty) {
          final decoded = jsonDecode(text);
          if (decoded is Map) {
            _cached = NetworkSettings.fromJson(Map<String, dynamic>.from(decoded));
          }
        }
      }
    } catch (_) {
      /* keep defaults */
    }
    _loaded = true;
    return _cached;
  }

  Future<NetworkSettings> save(NetworkSettings next) async {
    _cached = next;
    try {
      final file = await _file();
      if (file != null) {
        await file.writeAsString(
          const JsonEncoder.withIndent('  ').convert(next.toJson()),
          flush: true,
        );
      }
    } catch (_) {
      /* best-effort */
    }
    return _cached;
  }

  Future<NetworkSettings> patch(NetworkSettings Function(NetworkSettings) fn) {
    return save(fn(_cached));
  }
}

class NetworkSettings {
  const NetworkSettings({
    required this.tunnel,
    required this.dns,
    required this.routing,
    required this.speedTest,
    required this.subscription,
    required this.geoAssets,
    required this.advanced,
  });

  final TunnelPrefs tunnel;
  final DnsPrefs dns;
  final RoutingPrefs routing;
  final SpeedTestPrefs speedTest;
  final SubscriptionPrefs subscription;
  final GeoAssetsPrefs geoAssets;
  final AdvancedPrefs advanced;

  factory NetworkSettings.defaults() => NetworkSettings(
        tunnel: TunnelPrefs.defaults(),
        dns: DnsPrefs.defaults(),
        routing: RoutingPrefs.defaults(),
        speedTest: SpeedTestPrefs.defaults(),
        subscription: SubscriptionPrefs.defaults(),
        geoAssets: GeoAssetsPrefs.defaults(),
        advanced: AdvancedPrefs.defaults(),
      );

  factory NetworkSettings.fromJson(Map<String, dynamic> json) {
    final base = NetworkSettings.defaults();
    final settingsVersion = json['version'] as int? ?? 0;
    final tunnel = TunnelPrefs.fromJson(
      _map(json['tunnel']),
      base.tunnel,
    );
    return NetworkSettings(
      tunnel: settingsVersion < 2 && !tunnel.enforceRoutes
          ? tunnel.copyWith(enforceRoutes: true)
          : tunnel,
      dns: DnsPrefs.fromJson(_map(json['dns']), base.dns),
      routing: RoutingPrefs.fromJson(_map(json['routing']), base.routing),
      speedTest:
          SpeedTestPrefs.fromJson(_map(json['speedTest']), base.speedTest),
      subscription: SubscriptionPrefs.fromJson(
        _map(json['subscription']),
        base.subscription,
      ),
      geoAssets: GeoAssetsPrefs.fromJson(
        _map(json['geoAssets']),
        base.geoAssets,
      ),
      advanced: AdvancedPrefs.fromJson(_map(json['advanced']), base.advanced),
    );
  }

  Map<String, dynamic> toJson() => {
        'version': 2,
        'tunnel': tunnel.toJson(),
        'dns': dns.toJson(),
        'routing': routing.toJson(),
        'speedTest': speedTest.toJson(),
        'subscription': subscription.toJson(),
        'geoAssets': geoAssets.toJson(),
        'advanced': advanced.toJson(),
      };

  /// Preference extras offered to Android `startTunnel`; the native bridge
  /// forwards only its currently supported subset.
  Map<String, dynamic> toTunnelExtras() => {
        'enforceRoutes': tunnel.enforceRoutes,
        'killSwitch': tunnel.killSwitch,
        'includeAllNetworks': tunnel.includeAllNetworks,
        'includeLocalNetworks': tunnel.includeLocalNetworks,
        'dnsServer': dns.remoteDns,
        'domesticDns': dns.domesticDns,
        'fakeDns': dns.fakeDns,
        'applyDns': dns.applyToV2Ray,
        'dnsLog': dns.dnsLog,
        'dnsDisableCache': dns.disableCache,
        'dnsDisableFallback': dns.disableFallback,
        'dnsDisableFallbackIfMatch': dns.disableFallbackIfMatch,
        'domainStrategy': routing.domainStrategy,
        'manageRules': routing.manageRules,
        'routingRules': routing.rules.map((r) => r.toJson()).toList(),
        'proxyShareEnabled': advanced.proxyShareEnabled,
        'proxySharePort': advanced.proxySharePort,
        'onDemandEnabled': advanced.onDemandEnabled,
      };

  NetworkSettings copyWith({
    TunnelPrefs? tunnel,
    DnsPrefs? dns,
    RoutingPrefs? routing,
    SpeedTestPrefs? speedTest,
    SubscriptionPrefs? subscription,
    GeoAssetsPrefs? geoAssets,
    AdvancedPrefs? advanced,
  }) {
    return NetworkSettings(
      tunnel: tunnel ?? this.tunnel,
      dns: dns ?? this.dns,
      routing: routing ?? this.routing,
      speedTest: speedTest ?? this.speedTest,
      subscription: subscription ?? this.subscription,
      geoAssets: geoAssets ?? this.geoAssets,
      advanced: advanced ?? this.advanced,
    );
  }

  static Map<String, dynamic> _map(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
}

class TunnelPrefs {
  const TunnelPrefs({
    required this.killSwitch,
    required this.enforceRoutes,
    required this.includeAllNetworks,
    required this.includeLocalNetworks,
    this.autoSwitch = true,
  });

  final bool killSwitch;
  final bool enforceRoutes;
  final bool includeAllNetworks;
  final bool includeLocalNetworks;

  /// Try the profile's other connection types when one gets no answer.
  final bool autoSwitch;

  factory TunnelPrefs.defaults() => const TunnelPrefs(
        killSwitch: false,
        enforceRoutes: true,
        includeAllNetworks: true,
        includeLocalNetworks: false,
      );

  factory TunnelPrefs.fromJson(Map<String, dynamic> json, TunnelPrefs fallback) {
    return TunnelPrefs(
      killSwitch: json['killSwitch'] as bool? ?? fallback.killSwitch,
      enforceRoutes: json['enforceRoutes'] as bool? ?? fallback.enforceRoutes,
      includeAllNetworks:
          json['includeAllNetworks'] as bool? ?? fallback.includeAllNetworks,
      includeLocalNetworks: json['includeLocalNetworks'] as bool? ??
          fallback.includeLocalNetworks,
      autoSwitch: json['autoSwitch'] as bool? ?? fallback.autoSwitch,
    );
  }

  Map<String, dynamic> toJson() => {
        'killSwitch': killSwitch,
        'enforceRoutes': enforceRoutes,
        'includeAllNetworks': includeAllNetworks,
        'includeLocalNetworks': includeLocalNetworks,
        'autoSwitch': autoSwitch,
      };

  TunnelPrefs copyWith({
    bool? killSwitch,
    bool? enforceRoutes,
    bool? includeAllNetworks,
    bool? includeLocalNetworks,
    bool? autoSwitch,
  }) =>
      TunnelPrefs(
        killSwitch: killSwitch ?? this.killSwitch,
        enforceRoutes: enforceRoutes ?? this.enforceRoutes,
        includeAllNetworks: includeAllNetworks ?? this.includeAllNetworks,
        includeLocalNetworks: includeLocalNetworks ?? this.includeLocalNetworks,
        autoSwitch: autoSwitch ?? this.autoSwitch,
      );
}

class DnsPrefs {
  const DnsPrefs({
    required this.fakeDns,
    required this.queryStrategy,
    required this.remoteDns,
    required this.domesticDns,
    required this.servers,
    required this.applyToV2Ray,
    required this.applyToOpenVpn,
    this.dnsLog = false,
    this.disableCache = false,
    this.disableFallback = false,
    this.disableFallbackIfMatch = false,
  });

  final bool fakeDns;
  final String queryStrategy;
  final String remoteDns;
  final String domesticDns;
  final List<DnsServerEntry> servers;
  final bool applyToV2Ray;
  final bool applyToOpenVpn;
  final bool dnsLog;
  final bool disableCache;
  final bool disableFallback;
  final bool disableFallbackIfMatch;

  factory DnsPrefs.defaults() => const DnsPrefs(
        fakeDns: false,
        queryStrategy: 'UseIP',
        remoteDns: '1.1.1.1',
        domesticDns: '223.5.5.5',
        servers: const [
          DnsServerEntry(
            id: 'dns-cf-udp',
            label: 'Cloudflare UDP',
            address: '1.1.1.1',
            transport: 'udp',
            enabled: true,
          ),
          DnsServerEntry(
            id: 'dns-cf-doh',
            label: 'Cloudflare DoH',
            address: 'https://1.1.1.1/dns-query',
            transport: 'doh',
            enabled: false,
          ),
          DnsServerEntry(
            id: 'dns-google-udp',
            label: 'Google UDP',
            address: '8.8.8.8',
            transport: 'udp',
            enabled: true,
          ),
          DnsServerEntry(
            id: 'dns-quad9-udp',
            label: 'Quad9 UDP',
            address: '9.9.9.9',
            transport: 'udp',
            enabled: false,
          ),
        ],
        applyToV2Ray: true,
        applyToOpenVpn: false,
      );

  factory DnsPrefs.fromJson(Map<String, dynamic> json, DnsPrefs fallback) {
    final rawServers = json['servers'];
    final servers = rawServers is List
        ? rawServers
            .whereType<Map>()
            .map((item) =>
                DnsServerEntry.fromJson(Map<String, dynamic>.from(item)))
            .toList()
        : fallback.servers;
    return DnsPrefs(
      fakeDns: json['fakeDns'] as bool? ?? fallback.fakeDns,
      queryStrategy: json['queryStrategy'] as String? ?? fallback.queryStrategy,
      remoteDns: json['remoteDns'] as String? ?? fallback.remoteDns,
      domesticDns: json['domesticDns'] as String? ?? fallback.domesticDns,
      servers: servers.isEmpty ? fallback.servers : servers,
      applyToV2Ray: json['applyToV2Ray'] as bool? ?? fallback.applyToV2Ray,
      applyToOpenVpn: json['applyToOpenVpn'] as bool? ?? fallback.applyToOpenVpn,
      dnsLog: json['dnsLog'] as bool? ?? fallback.dnsLog,
      disableCache: json['disableCache'] as bool? ?? fallback.disableCache,
      disableFallback:
          json['disableFallback'] as bool? ?? fallback.disableFallback,
      disableFallbackIfMatch: json['disableFallbackIfMatch'] as bool? ??
          fallback.disableFallbackIfMatch,
    );
  }

  Map<String, dynamic> toJson() => {
        'fakeDns': fakeDns,
        'queryStrategy': queryStrategy,
        'remoteDns': remoteDns,
        'domesticDns': domesticDns,
        'servers': servers.map((server) => server.toJson()).toList(),
        'applyToV2Ray': applyToV2Ray,
        'applyToOpenVpn': applyToOpenVpn,
        'dnsLog': dnsLog,
        'disableCache': disableCache,
        'disableFallback': disableFallback,
        'disableFallbackIfMatch': disableFallbackIfMatch,
      };

  DnsPrefs copyWith({
    bool? fakeDns,
    String? queryStrategy,
    String? remoteDns,
    String? domesticDns,
    List<DnsServerEntry>? servers,
    bool? applyToV2Ray,
    bool? applyToOpenVpn,
    bool? dnsLog,
    bool? disableCache,
    bool? disableFallback,
    bool? disableFallbackIfMatch,
  }) =>
      DnsPrefs(
        fakeDns: fakeDns ?? this.fakeDns,
        queryStrategy: queryStrategy ?? this.queryStrategy,
        remoteDns: remoteDns ?? this.remoteDns,
        domesticDns: domesticDns ?? this.domesticDns,
        servers: servers ?? this.servers,
        applyToV2Ray: applyToV2Ray ?? this.applyToV2Ray,
        applyToOpenVpn: applyToOpenVpn ?? this.applyToOpenVpn,
        dnsLog: dnsLog ?? this.dnsLog,
        disableCache: disableCache ?? this.disableCache,
        disableFallback: disableFallback ?? this.disableFallback,
        disableFallbackIfMatch:
            disableFallbackIfMatch ?? this.disableFallbackIfMatch,
      );
}

class DnsServerEntry {
  const DnsServerEntry({
    required this.id,
    required this.label,
    required this.address,
    required this.transport,
    required this.enabled,
  });

  final String id;
  final String label;
  final String address;
  final String transport;
  final bool enabled;

  factory DnsServerEntry.create({
    String label = 'Custom DNS',
    String address = '1.1.1.1',
    String transport = 'udp',
  }) {
    final id = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    return DnsServerEntry(
      id: 'dns-$id',
      label: label,
      address: address,
      transport: transport,
      enabled: true,
    );
  }

  factory DnsServerEntry.fromJson(Map<String, dynamic> json) => DnsServerEntry(
        id: (json['id'] as String?)?.trim().isNotEmpty == true
            ? json['id'] as String
            : 'dns-${json.hashCode}',
        label: (json['label'] as String?)?.trim().isNotEmpty == true
            ? (json['label'] as String).trim()
            : 'Custom DNS',
        address: (json['address'] as String?) ?? '',
        transport: (json['transport'] as String?) ?? 'udp',
        enabled: json['enabled'] as bool? ?? true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'address': address,
        'transport': transport,
        'enabled': enabled,
      };

  DnsServerEntry copyWith({
    String? label,
    String? address,
    String? transport,
    bool? enabled,
  }) =>
      DnsServerEntry(
        id: id,
        label: label ?? this.label,
        address: address ?? this.address,
        transport: transport ?? this.transport,
        enabled: enabled ?? this.enabled,
      );
}

/// Lite routing rule (desktop-compatible shape; geo tags optional).
class RoutingRule {
  const RoutingRule({
    required this.id,
    required this.name,
    required this.enabled,
    required this.action,
    this.domains = const [],
    this.ips = const [],
    this.geosite = const [],
    this.geoip = const [],
    this.port = '',
    this.protocol = '',
    this.network = '',
  });

  final String id;
  final String name;
  final bool enabled;
  /// `proxy` | `direct` | `block`
  final String action;
  final List<String> domains;
  final List<String> ips;
  final List<String> geosite;
  final List<String> geoip;
  final String port;
  final String protocol;
  final String network;

  factory RoutingRule.create({
    required String name,
    String action = 'proxy',
    List<String> domains = const [],
    List<String> ips = const [],
  }) {
    final stamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    return RoutingRule(
      id: 'rule-$stamp',
      name: name,
      enabled: true,
      action: action,
      domains: domains,
      ips: ips,
    );
  }

  factory RoutingRule.fromJson(Map<String, dynamic> json) {
    List<String> asList(dynamic v) {
      if (v is List) return v.map((e) => e.toString()).toList();
      if (v is String && v.trim().isNotEmpty) {
        return v.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
      }
      return const [];
    }

    return RoutingRule(
      id: (json['id'] as String?)?.trim().isNotEmpty == true
          ? json['id'] as String
          : 'rule-${json.hashCode}',
      name: (json['name'] as String?)?.trim().isNotEmpty == true
          ? (json['name'] as String).trim()
          : 'Rule',
      enabled: json['enabled'] as bool? ?? true,
      action: (json['action'] as String?)?.trim().isNotEmpty == true
          ? (json['action'] as String).trim()
          : 'proxy',
      domains: asList(json['domains']),
      ips: asList(json['ips']),
      geosite: asList(json['geosite']),
      geoip: asList(json['geoip']),
      port: (json['port'] as String?) ?? '',
      protocol: (json['protocol'] as String?) ?? '',
      network: (json['network'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'enabled': enabled,
        'action': action,
        'domains': domains,
        'ips': ips,
        if (geosite.isNotEmpty) 'geosite': geosite,
        if (geoip.isNotEmpty) 'geoip': geoip,
        if (port.isNotEmpty) 'port': port,
        if (protocol.isNotEmpty) 'protocol': protocol,
        if (network.isNotEmpty) 'network': network,
      };

  String get criteriaSummary {
    final parts = <String>[
      if (domains.isNotEmpty) 'domains:${domains.join(',')}',
      if (ips.isNotEmpty) 'ips:${ips.join(',')}',
      if (geosite.isNotEmpty) 'geosite:${geosite.join(',')}',
      if (geoip.isNotEmpty) 'geoip:${geoip.join(',')}',
      if (port.isNotEmpty) 'port:$port',
      if (protocol.isNotEmpty) 'protocol:$protocol',
      if (network.isNotEmpty) 'net:$network',
    ];
    return parts.isEmpty ? '(match any)' : parts.join(' · ');
  }

  RoutingRule copyWith({
    String? id,
    String? name,
    bool? enabled,
    String? action,
    List<String>? domains,
    List<String>? ips,
    List<String>? geosite,
    List<String>? geoip,
    String? port,
    String? protocol,
    String? network,
  }) =>
      RoutingRule(
        id: id ?? this.id,
        name: name ?? this.name,
        enabled: enabled ?? this.enabled,
        action: action ?? this.action,
        domains: domains ?? this.domains,
        ips: ips ?? this.ips,
        geosite: geosite ?? this.geosite,
        geoip: geoip ?? this.geoip,
        port: port ?? this.port,
        protocol: protocol ?? this.protocol,
        network: network ?? this.network,
      );
}

class RoutingPrefs {
  const RoutingPrefs({
    required this.domainStrategy,
    required this.manageRules,
    this.rules = const [],
  });

  final String domainStrategy;
  final bool manageRules;
  final List<RoutingRule> rules;

  factory RoutingPrefs.defaults() => const RoutingPrefs(
        domainStrategy: 'AsIs',
        manageRules: false,
        rules: [],
      );

  factory RoutingPrefs.fromJson(
    Map<String, dynamic> json,
    RoutingPrefs fallback,
  ) {
    final rawRules = json['rules'];
    final rules = <RoutingRule>[];
    if (rawRules is List) {
      for (final item in rawRules) {
        if (item is Map) {
          rules.add(RoutingRule.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    return RoutingPrefs(
      domainStrategy:
          json['domainStrategy'] as String? ?? fallback.domainStrategy,
      manageRules: json['manageRules'] as bool? ?? fallback.manageRules,
      rules: rules,
    );
  }

  Map<String, dynamic> toJson() => {
        'domainStrategy': domainStrategy,
        'manageRules': manageRules,
        'rules': rules.map((r) => r.toJson()).toList(),
      };

  RoutingPrefs copyWith({
    String? domainStrategy,
    bool? manageRules,
    List<RoutingRule>? rules,
  }) =>
      RoutingPrefs(
        domainStrategy: domainStrategy ?? this.domainStrategy,
        manageRules: manageRules ?? this.manageRules,
        rules: rules ?? this.rules,
      );
}

class SpeedTestPrefs {
  const SpeedTestPrefs({
    required this.method,
    required this.timeoutSec,
    required this.concurrent,
    required this.endpointKey,
  });

  final String method;
  final int timeoutSec;
  final int concurrent;
  final String endpointKey;

  factory SpeedTestPrefs.defaults() => const SpeedTestPrefs(
        method: 'tcp',
        timeoutSec: 3,
        concurrent: 5,
        endpointKey: 'cloudflare',
      );

  factory SpeedTestPrefs.fromJson(
    Map<String, dynamic> json,
    SpeedTestPrefs fallback,
  ) {
    return SpeedTestPrefs(
      method: json['method'] as String? ?? fallback.method,
      timeoutSec: (json['timeoutSec'] as num?)?.toInt() ?? fallback.timeoutSec,
      concurrent: (json['concurrent'] as num?)?.toInt() ?? fallback.concurrent,
      endpointKey: json['endpointKey'] as String? ?? fallback.endpointKey,
    );
  }

  Map<String, dynamic> toJson() => {
        'method': method,
        'timeoutSec': timeoutSec,
        'concurrent': concurrent,
        'endpointKey': endpointKey,
      };

  SpeedTestPrefs copyWith({
    String? method,
    int? timeoutSec,
    int? concurrent,
    String? endpointKey,
  }) =>
      SpeedTestPrefs(
        method: method ?? this.method,
        timeoutSec: timeoutSec ?? this.timeoutSec,
        concurrent: concurrent ?? this.concurrent,
        endpointKey: endpointKey ?? this.endpointKey,
      );
}

class SubscriptionPrefs {
  const SubscriptionPrefs({
    required this.autoUpdate,
    required this.showAnnouncements,
    required this.sendHwid,
    required this.userAgent,
  });

  final bool autoUpdate;
  final bool showAnnouncements;
  final bool sendHwid;
  final String userAgent;

  factory SubscriptionPrefs.defaults() => const SubscriptionPrefs(
        autoUpdate: true,
        showAnnouncements: true,
        sendHwid: false,
        userAgent: 'andvpn',
      );

  factory SubscriptionPrefs.fromJson(
    Map<String, dynamic> json,
    SubscriptionPrefs fallback,
  ) {
    return SubscriptionPrefs(
      autoUpdate: json['autoUpdate'] as bool? ?? fallback.autoUpdate,
      showAnnouncements:
          json['showAnnouncements'] as bool? ?? fallback.showAnnouncements,
      sendHwid: json['sendHwid'] as bool? ?? fallback.sendHwid,
      userAgent: json['userAgent'] as String? ?? fallback.userAgent,
    );
  }

  Map<String, dynamic> toJson() => {
        'autoUpdate': autoUpdate,
        'showAnnouncements': showAnnouncements,
        'sendHwid': sendHwid,
        'userAgent': userAgent,
      };

  SubscriptionPrefs copyWith({
    bool? autoUpdate,
    bool? showAnnouncements,
    bool? sendHwid,
    String? userAgent,
  }) =>
      SubscriptionPrefs(
        autoUpdate: autoUpdate ?? this.autoUpdate,
        showAnnouncements: showAnnouncements ?? this.showAnnouncements,
        sendHwid: sendHwid ?? this.sendHwid,
        userAgent: userAgent ?? this.userAgent,
      );
}

class GeoAssetsPrefs {
  const GeoAssetsPrefs({
    required this.source,
    required this.statusNote,
  });

  final String source;
  final String statusNote;

  factory GeoAssetsPrefs.defaults() => const GeoAssetsPrefs(
        source: 'v2fly/domain-list-community',
        statusNote: '',
      );

  factory GeoAssetsPrefs.fromJson(
    Map<String, dynamic> json,
    GeoAssetsPrefs fallback,
  ) =>
      GeoAssetsPrefs(
        source: json['source'] as String? ?? fallback.source,
        statusNote: json['statusNote'] as String? ?? fallback.statusNote,
      );

  Map<String, dynamic> toJson() => {
        'source': source,
        'statusNote': statusNote,
      };

  GeoAssetsPrefs copyWith({
    String? source,
    String? statusNote,
  }) =>
      GeoAssetsPrefs(
        source: source ?? this.source,
        statusNote: statusNote ?? this.statusNote,
      );
}

class AdvancedPrefs {
  const AdvancedPrefs({
    required this.proxyShareEnabled,
    required this.proxySharePort,
    required this.onDemandEnabled,
  });

  final bool proxyShareEnabled;
  final int proxySharePort;
  final bool onDemandEnabled;

  factory AdvancedPrefs.defaults() => const AdvancedPrefs(
        proxyShareEnabled: false,
        proxySharePort: 10808,
        onDemandEnabled: false,
      );

  factory AdvancedPrefs.fromJson(
    Map<String, dynamic> json,
    AdvancedPrefs fallback,
  ) {
    return AdvancedPrefs(
      proxyShareEnabled:
          json['proxyShareEnabled'] as bool? ?? fallback.proxyShareEnabled,
      proxySharePort:
          (json['proxySharePort'] as num?)?.toInt() ?? fallback.proxySharePort,
      onDemandEnabled:
          json['onDemandEnabled'] as bool? ?? fallback.onDemandEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'proxyShareEnabled': proxyShareEnabled,
        'proxySharePort': proxySharePort,
        'onDemandEnabled': onDemandEnabled,
      };

  AdvancedPrefs copyWith({
    bool? proxyShareEnabled,
    int? proxySharePort,
    bool? onDemandEnabled,
  }) =>
      AdvancedPrefs(
        proxyShareEnabled: proxyShareEnabled ?? this.proxyShareEnabled,
        proxySharePort: proxySharePort ?? this.proxySharePort,
        onDemandEnabled: onDemandEnabled ?? this.onDemandEnabled,
      );
}
