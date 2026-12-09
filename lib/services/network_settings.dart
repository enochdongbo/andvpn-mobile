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
    required this.advanced,
  });

  final TunnelPrefs tunnel;
  final DnsPrefs dns;
  final RoutingPrefs routing;
  final SpeedTestPrefs speedTest;
  final SubscriptionPrefs subscription;
  final AdvancedPrefs advanced;

  factory NetworkSettings.defaults() => NetworkSettings(
        tunnel: TunnelPrefs.defaults(),
        dns: DnsPrefs.defaults(),
        routing: RoutingPrefs.defaults(),
        speedTest: SpeedTestPrefs.defaults(),
        subscription: SubscriptionPrefs.defaults(),
        advanced: AdvancedPrefs.defaults(),
      );

  factory NetworkSettings.fromJson(Map<String, dynamic> json) {
    final base = NetworkSettings.defaults();
    return NetworkSettings(
      tunnel: TunnelPrefs.fromJson(
        _map(json['tunnel']),
        base.tunnel,
      ),
      dns: DnsPrefs.fromJson(_map(json['dns']), base.dns),
      routing: RoutingPrefs.fromJson(_map(json['routing']), base.routing),
      speedTest:
          SpeedTestPrefs.fromJson(_map(json['speedTest']), base.speedTest),
      subscription: SubscriptionPrefs.fromJson(
        _map(json['subscription']),
        base.subscription,
      ),
      advanced: AdvancedPrefs.fromJson(_map(json['advanced']), base.advanced),
    );
  }

  Map<String, dynamic> toJson() => {
        'version': 1,
        'tunnel': tunnel.toJson(),
        'dns': dns.toJson(),
        'routing': routing.toJson(),
        'speedTest': speedTest.toJson(),
        'subscription': subscription.toJson(),
        'advanced': advanced.toJson(),
      };

  /// Extras passed into Android `startTunnel` for route/DNS policy.
  Map<String, dynamic> toTunnelExtras() => {
        'enforceRoutes': tunnel.enforceRoutes,
        'killSwitch': tunnel.killSwitch,
        'includeAllNetworks': tunnel.includeAllNetworks,
        'includeLocalNetworks': tunnel.includeLocalNetworks,
        'dnsServer': dns.remoteDns,
        'fakeDns': dns.fakeDns,
        'applyDns': dns.applyToV2Ray,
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
    AdvancedPrefs? advanced,
  }) {
    return NetworkSettings(
      tunnel: tunnel ?? this.tunnel,
      dns: dns ?? this.dns,
      routing: routing ?? this.routing,
      speedTest: speedTest ?? this.speedTest,
      subscription: subscription ?? this.subscription,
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
  });

  final bool killSwitch;
  final bool enforceRoutes;
  final bool includeAllNetworks;
  final bool includeLocalNetworks;

  factory TunnelPrefs.defaults() => const TunnelPrefs(
        killSwitch: false,
        enforceRoutes: false,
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
    );
  }

  Map<String, dynamic> toJson() => {
        'killSwitch': killSwitch,
        'enforceRoutes': enforceRoutes,
        'includeAllNetworks': includeAllNetworks,
        'includeLocalNetworks': includeLocalNetworks,
      };

  TunnelPrefs copyWith({
    bool? killSwitch,
    bool? enforceRoutes,
    bool? includeAllNetworks,
    bool? includeLocalNetworks,
  }) =>
      TunnelPrefs(
        killSwitch: killSwitch ?? this.killSwitch,
        enforceRoutes: enforceRoutes ?? this.enforceRoutes,
        includeAllNetworks: includeAllNetworks ?? this.includeAllNetworks,
        includeLocalNetworks: includeLocalNetworks ?? this.includeLocalNetworks,
      );
}

class DnsPrefs {
  const DnsPrefs({
    required this.fakeDns,
    required this.queryStrategy,
    required this.remoteDns,
    required this.domesticDns,
    required this.applyToV2Ray,
    required this.applyToOpenVpn,
  });

  final bool fakeDns;
  final String queryStrategy;
  final String remoteDns;
  final String domesticDns;
  final bool applyToV2Ray;
  final bool applyToOpenVpn;

  factory DnsPrefs.defaults() => const DnsPrefs(
        fakeDns: false,
        queryStrategy: 'UseIP',
        remoteDns: '1.1.1.1',
        domesticDns: '223.5.5.5',
        applyToV2Ray: true,
        applyToOpenVpn: false,
      );

  factory DnsPrefs.fromJson(Map<String, dynamic> json, DnsPrefs fallback) {
    return DnsPrefs(
      fakeDns: json['fakeDns'] as bool? ?? fallback.fakeDns,
      queryStrategy: json['queryStrategy'] as String? ?? fallback.queryStrategy,
      remoteDns: json['remoteDns'] as String? ?? fallback.remoteDns,
      domesticDns: json['domesticDns'] as String? ?? fallback.domesticDns,
      applyToV2Ray: json['applyToV2Ray'] as bool? ?? fallback.applyToV2Ray,
      applyToOpenVpn: json['applyToOpenVpn'] as bool? ?? fallback.applyToOpenVpn,
    );
  }

  Map<String, dynamic> toJson() => {
        'fakeDns': fakeDns,
        'queryStrategy': queryStrategy,
        'remoteDns': remoteDns,
        'domesticDns': domesticDns,
        'applyToV2Ray': applyToV2Ray,
        'applyToOpenVpn': applyToOpenVpn,
      };

  DnsPrefs copyWith({
    bool? fakeDns,
    String? queryStrategy,
    String? remoteDns,
    String? domesticDns,
    bool? applyToV2Ray,
    bool? applyToOpenVpn,
  }) =>
      DnsPrefs(
        fakeDns: fakeDns ?? this.fakeDns,
        queryStrategy: queryStrategy ?? this.queryStrategy,
        remoteDns: remoteDns ?? this.remoteDns,
        domesticDns: domesticDns ?? this.domesticDns,
        applyToV2Ray: applyToV2Ray ?? this.applyToV2Ray,
        applyToOpenVpn: applyToOpenVpn ?? this.applyToOpenVpn,
      );
}

class RoutingPrefs {
  const RoutingPrefs({
    required this.domainStrategy,
    required this.manageRules,
  });

  final String domainStrategy;
  final bool manageRules;

  factory RoutingPrefs.defaults() => const RoutingPrefs(
        domainStrategy: 'AsIs',
        manageRules: false,
      );

  factory RoutingPrefs.fromJson(
    Map<String, dynamic> json,
    RoutingPrefs fallback,
  ) {
    return RoutingPrefs(
      domainStrategy:
          json['domainStrategy'] as String? ?? fallback.domainStrategy,
      manageRules: json['manageRules'] as bool? ?? fallback.manageRules,
    );
  }

  Map<String, dynamic> toJson() => {
        'domainStrategy': domainStrategy,
        'manageRules': manageRules,
      };

  RoutingPrefs copyWith({String? domainStrategy, bool? manageRules}) =>
      RoutingPrefs(
        domainStrategy: domainStrategy ?? this.domainStrategy,
        manageRules: manageRules ?? this.manageRules,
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
