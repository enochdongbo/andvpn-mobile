import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../services/file_pick.dart';
import '../../services/geo_asset_manager.dart';
import '../../services/network_settings.dart';
import '../../services/traffic_format.dart';

Future<void> openTunnelSettings(
  BuildContext context,
  NetworkSettingsStore store,
) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => _TunnelPage(store: store),
    ),
  );
}

Future<void> openDnsSettings(
  BuildContext context,
  NetworkSettingsStore store,
) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => _DnsPage(store: store)),
  );
}

Future<void> openRoutingSettings(
  BuildContext context,
  NetworkSettingsStore store,
) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => _RoutingPage(store: store)),
  );
}

Future<void> openSubscriptionSettings(
  BuildContext context,
  NetworkSettingsStore store,
) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => _SubscriptionPage(store: store)),
  );
}

Future<void> openSpeedTestSettings(
  BuildContext context,
  NetworkSettingsStore store,
) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => _SpeedTestPage(store: store)),
  );
}

Future<void> openAdvancedSettings(
  BuildContext context,
  NetworkSettingsStore store,
) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => _AdvancedPage(store: store)),
  );
}

class _SettingsScaffold extends StatelessWidget {
  const _SettingsScaffold({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [child],
      ),
    );
  }
}

class _TunnelPage extends StatefulWidget {
  const _TunnelPage({required this.store});
  final NetworkSettingsStore store;

  @override
  State<_TunnelPage> createState() => _TunnelPageState();
}

class _TunnelPageState extends State<_TunnelPage> {
  late TunnelPrefs _prefs = widget.store.current.tunnel;

  Future<void> _set(TunnelPrefs next) async {
    setState(() => _prefs = next);
    await widget.store.patch((s) => s.copyWith(tunnel: next));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return _SettingsScaffold(
      title: t.settingsTunnel,
      child: Column(
        children: [
          SwitchListTile(
            title: Text(t.settingsKillSwitch),
            subtitle: Text(t.settingsKillSwitchHint),
            value: _prefs.killSwitch,
            onChanged: (v) => _set(_prefs.copyWith(killSwitch: v)),
          ),
          SwitchListTile(
            title: Text(t.settingsEnforceRoutes),
            subtitle: Text(t.settingsEnforceRoutesHint),
            value: _prefs.enforceRoutes,
            onChanged: (v) => _set(_prefs.copyWith(enforceRoutes: v)),
          ),
          SwitchListTile(
            title: Text(t.settingsIncludeAll),
            subtitle: Text(t.settingsIncludeAllHint),
            value: _prefs.includeAllNetworks,
            onChanged: (v) => _set(_prefs.copyWith(includeAllNetworks: v)),
          ),
          SwitchListTile(
            title: Text(t.settingsIncludeLocal),
            subtitle: Text(t.settingsIncludeLocalHint),
            value: _prefs.includeLocalNetworks,
            onChanged: (v) => _set(_prefs.copyWith(includeLocalNetworks: v)),
          ),
        ],
      ),
    );
  }
}

class _DnsPage extends StatefulWidget {
  const _DnsPage({required this.store});
  final NetworkSettingsStore store;

  @override
  State<_DnsPage> createState() => _DnsPageState();
}

class _DnsPageState extends State<_DnsPage> {
  late DnsPrefs _prefs = widget.store.current.dns;
  late final TextEditingController _remote =
      TextEditingController(text: _prefs.remoteDns);
  late final TextEditingController _domestic =
      TextEditingController(text: _prefs.domesticDns);

  @override
  void dispose() {
    _remote.dispose();
    _domestic.dispose();
    super.dispose();
  }

  Future<void> _set(DnsPrefs next) async {
    setState(() => _prefs = next);
    await widget.store.patch((s) => s.copyWith(dns: next));
  }

  Future<void> _editServer({DnsServerEntry? existing}) async {
    final t = AppLocalizations.of(context);
    final labelCtrl = TextEditingController(text: existing?.label ?? '');
    final addressCtrl = TextEditingController(
      text: existing?.address ?? '1.1.1.1',
    );
    var transport = existing?.transport ?? 'udp';

    final saved = await showDialog<DnsServerEntry>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(t.settingsDnsServers),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: labelCtrl,
                  decoration: InputDecoration(
                    labelText: t.settingsRuleName,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: addressCtrl,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    labelText: t.settingsDnsAddress,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: transport,
                  decoration: InputDecoration(
                    labelText: t.settingsDnsTransport,
                    border: const OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'udp', child: Text('DoU')),
                    DropdownMenuItem(value: 'tcp', child: Text('TCP')),
                    DropdownMenuItem(value: 'doh', child: Text('DoH')),
                    DropdownMenuItem(value: 'dot', child: Text('DoT')),
                  ],
                  onChanged: (value) {
                    if (value != null) setLocal(() => transport = value);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(t.cancel),
            ),
            FilledButton(
              onPressed: () {
                final address = addressCtrl.text.trim();
                if (address.isEmpty) return;
                final label = labelCtrl.text.trim();
                Navigator.pop(
                  ctx,
                  existing == null
                      ? DnsServerEntry.create(
                          label: label.isEmpty ? t.settingsDnsServers : label,
                          address: address,
                          transport: transport,
                        )
                      : existing.copyWith(
                          label: label.isEmpty ? t.settingsDnsServers : label,
                          address: address,
                          transport: transport,
                        ),
                );
              },
              child: Text(t.actionSave),
            ),
          ],
        ),
      ),
    );
    labelCtrl.dispose();
    addressCtrl.dispose();
    if (saved == null) return;

    final servers = List<DnsServerEntry>.from(_prefs.servers);
    final index = servers.indexWhere((server) => server.id == saved.id);
    if (index >= 0) {
      servers[index] = saved;
    } else {
      servers.add(saved);
    }
    await _set(_prefs.copyWith(servers: servers));
  }

  Future<void> _removeServer(String id) async {
    if (_prefs.servers.length <= 1) return;
    await _set(
      _prefs.copyWith(
        servers: _prefs.servers.where((server) => server.id != id).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return _SettingsScaffold(
      title: t.settingsDns,
      child: Column(
        children: [
          SwitchListTile(
            title: Text(t.settingsFakeDns),
            value: _prefs.fakeDns,
            onChanged: (v) => _set(_prefs.copyWith(fakeDns: v)),
          ),
          SwitchListTile(
            title: Text(t.settingsApplyDnsV2Ray),
            value: _prefs.applyToV2Ray,
            onChanged: (v) => _set(_prefs.copyWith(applyToV2Ray: v)),
          ),
          SwitchListTile(
            title: Text(t.settingsApplyDnsOpenVpn),
            value: _prefs.applyToOpenVpn,
            onChanged: (v) => _set(_prefs.copyWith(applyToOpenVpn: v)),
          ),
          ListTile(
            title: Text(t.settingsQueryStrategy),
            subtitle: Text(_prefs.queryStrategy),
            trailing: DropdownButton<String>(
              value: _prefs.queryStrategy,
              items: const [
                DropdownMenuItem(value: 'UseIP', child: Text('UseIP')),
                DropdownMenuItem(value: 'UseIPv4', child: Text('UseIPv4')),
                DropdownMenuItem(value: 'UseIPv6', child: Text('UseIPv6')),
              ],
              onChanged: (v) {
                if (v != null) _set(_prefs.copyWith(queryStrategy: v));
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _remote,
              decoration: InputDecoration(
                labelText: t.settingsRemoteDns,
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (v) => _set(_prefs.copyWith(remoteDns: v.trim())),
              onEditingComplete: () =>
                  _set(_prefs.copyWith(remoteDns: _remote.text.trim())),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _domestic,
              decoration: InputDecoration(
                labelText: t.settingsDomesticDns,
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (v) => _set(_prefs.copyWith(domesticDns: v.trim())),
              onEditingComplete: () =>
                  _set(_prefs.copyWith(domesticDns: _domestic.text.trim())),
            ),
          ),
          const Divider(height: 24),
          ListTile(
            dense: true,
            title: Text(t.settingsDnsOptions),
            subtitle: Text(t.settingsDnsOptionsHint),
          ),
          SwitchListTile(
            title: Text(t.settingsDnsLog),
            subtitle: Text(t.settingsDnsLogHint),
            value: _prefs.dnsLog,
            onChanged: (v) => _set(_prefs.copyWith(dnsLog: v)),
          ),
          SwitchListTile(
            title: Text(t.settingsDnsDisableCache),
            subtitle: Text(t.settingsDnsDisableCacheHint),
            value: _prefs.disableCache,
            onChanged: (v) => _set(_prefs.copyWith(disableCache: v)),
          ),
          SwitchListTile(
            title: Text(t.settingsDnsDisableFallback),
            subtitle: Text(t.settingsDnsDisableFallbackHint),
            value: _prefs.disableFallback,
            onChanged: (v) => _set(_prefs.copyWith(disableFallback: v)),
          ),
          SwitchListTile(
            title: Text(t.settingsDnsDisableFallbackIfMatch),
            subtitle: Text(t.settingsDnsDisableFallbackIfMatchHint),
            value: _prefs.disableFallbackIfMatch,
            onChanged: (v) => _set(_prefs.copyWith(disableFallbackIfMatch: v)),
          ),
          const Divider(height: 24),
          ListTile(
            title: Text(t.settingsDnsServers),
            subtitle: Text(t.settingsDnsServersHint),
            trailing: IconButton(
              tooltip: t.settingsAddDnsServer,
              onPressed: () => _editServer(),
              icon: const Icon(Icons.add),
            ),
          ),
          for (final server in _prefs.servers)
            ListTile(
              leading: Checkbox(
                value: server.enabled,
                onChanged: (enabled) {
                  final servers = _prefs.servers
                      .map(
                        (item) => item.id == server.id
                            ? item.copyWith(enabled: enabled ?? false)
                            : item,
                      )
                      .toList();
                  _set(_prefs.copyWith(servers: servers));
                },
              ),
              title: Text(server.label),
              subtitle: Text('${server.address} · ${server.transport}'),
              onTap: () => _editServer(existing: server),
              trailing: IconButton(
                tooltip: t.configsRemove,
                onPressed: _prefs.servers.length <= 1
                    ? null
                    : () => _removeServer(server.id),
                icon: const Icon(Icons.delete_outline),
              ),
            ),
        ],
      ),
    );
  }
}

class _RoutingPage extends StatefulWidget {
  const _RoutingPage({required this.store});
  final NetworkSettingsStore store;

  @override
  State<_RoutingPage> createState() => _RoutingPageState();
}

class _RoutingPageState extends State<_RoutingPage> {
  late RoutingPrefs _prefs = widget.store.current.routing;
  late GeoAssetsPrefs _geoAssets = widget.store.current.geoAssets;
  late final TextEditingController _geoSource =
      TextEditingController(text: _geoAssets.source);
  late final TextEditingController _geoUrl = TextEditingController();
  final FilePick _filePicker = FilePick();
  final GeoAssetManager _geoAssetManager = GeoAssetManager();
  List<GeoAssetRecord> _installedGeoAssets = const [];
  bool _geoBusy = false;
  String? _geoError;
  String? _geoProgressMessage;
  double? _geoProgressValue;

  @override
  void initState() {
    super.initState();
    _refreshGeoAssets();
  }

  @override
  void dispose() {
    _geoSource.dispose();
    _geoUrl.dispose();
    _geoAssetManager.dispose();
    super.dispose();
  }

  Future<void> _set(RoutingPrefs next) async {
    setState(() => _prefs = next);
    await widget.store.patch((s) => s.copyWith(routing: next));
  }

  Future<void> _saveGeoSource(String source) async {
    final trimmed = source.trim();
    if (trimmed.isEmpty) return;
    final next = _geoAssets.copyWith(source: trimmed);
    setState(() => _geoAssets = next);
    await widget.store.patch((s) => s.copyWith(geoAssets: next));
  }

  Future<void> _refreshGeoAssets() async {
    try {
      final assets = await _geoAssetManager.listAssets();
      if (!mounted) return;
      setState(() {
        _installedGeoAssets = assets;
        _geoError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _geoError = AppLocalizations.of(context)
            .settingsGeoAssetError(error.toString());
      });
    }
  }

  Future<void> _saveGeoStatus(String status) async {
    if (!mounted) return;
    final next = _geoAssets.copyWith(statusNote: status);
    setState(() => _geoAssets = next);
    await widget.store.patch((s) => s.copyWith(geoAssets: next));
  }

  Future<void> _runGeoAction(Future<String?> Function() action) async {
    if (_geoBusy) return;
    setState(() {
      _geoBusy = true;
      _geoProgressMessage = null;
      _geoProgressValue = null;
      _geoError = null;
    });
    try {
      final status = await action();
      if (!mounted) return;
      if (status != null) await _saveGeoStatus(status);
    } catch (error) {
      if (!mounted) return;
      final message =
          AppLocalizations.of(context).settingsGeoAssetError(error.toString());
      await _saveGeoStatus(message);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    } finally {
      await _refreshGeoAssets();
      if (mounted) {
        setState(() {
          _geoBusy = false;
          _geoProgressMessage = null;
          _geoProgressValue = null;
        });
      }
    }
  }

  void _onGeoProgress(String name, int received, int? total) {
    if (!mounted) return;
    final t = AppLocalizations.of(context);
    setState(() {
      _geoProgressMessage = t.settingsGeoAssetProgress(
        name,
        formatDataBytes(received),
        total == null ? '—' : formatDataBytes(total),
      );
      _geoProgressValue = total == null || total <= 0
          ? null
          : (received / total).clamp(0, 1).toDouble();
    });
  }

  Future<String?> _importGeoFile() async {
    final t = AppLocalizations.of(context);
    final picked = await _filePicker.pickGeoAssetFile();
    if (picked == null) return null;
    final asset = await _geoAssetManager.importFile(
      picked.path,
      fileName: picked.name,
    );
    return t.settingsGeoAssetStored(
      asset.name,
      formatDataBytes(asset.sizeBytes ?? 0),
    );
  }

  Future<String?> _importGeoUrl() async {
    final t = AppLocalizations.of(context);
    final asset = await _geoAssetManager.importFromUrl(
      _geoUrl.text,
      onProgress: _onGeoProgress,
    );
    _geoUrl.clear();
    return t.settingsGeoAssetStored(
      asset.name,
      formatDataBytes(asset.sizeBytes ?? 0),
    );
  }

  Future<String?> _downloadGeoAssets() async {
    final t = AppLocalizations.of(context);
    final sourceRepository = _geoSource.text.trim();
    await _saveGeoSource(sourceRepository);
    final assets = await _geoAssetManager.downloadLatest(
      sourceRepository: sourceRepository,
      onProgress: _onGeoProgress,
    );
    return t.settingsGeoAssetsDownloaded(
      assets.map((asset) => asset.name).join(', '),
    );
  }

  Future<void> _editRule({RoutingRule? existing}) async {
    final t = AppLocalizations.of(context);
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final domainsCtrl = TextEditingController(
      text: (existing?.domains ?? const []).join(', '),
    );
    final ipsCtrl = TextEditingController(
      text: (existing?.ips ?? const []).join(', '),
    );
    final geositeCtrl = TextEditingController(
      text: (existing?.geosite ?? const []).join(', '),
    );
    final geoipCtrl = TextEditingController(
      text: (existing?.geoip ?? const []).join(', '),
    );
    final portCtrl = TextEditingController(text: existing?.port ?? '');
    final protocolCtrl = TextEditingController(text: existing?.protocol ?? '');
    final networkCtrl = TextEditingController(text: existing?.network ?? '');
    var action = existing?.action ?? 'proxy';

    final saved = await showDialog<RoutingRule>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            return AlertDialog(
              title: Text(
                existing == null ? t.settingsRuleAdd : t.settingsRuleEdit,
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: t.settingsRuleName,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: action,
                      decoration: InputDecoration(
                        labelText: t.settingsRuleAction,
                        border: const OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'proxy', child: Text('proxy')),
                        DropdownMenuItem(value: 'direct', child: Text('direct')),
                        DropdownMenuItem(value: 'block', child: Text('block')),
                      ],
                      onChanged: (v) {
                        if (v != null) setLocal(() => action = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: domainsCtrl,
                      decoration: InputDecoration(
                        labelText: t.settingsRuleDomains,
                        hintText: 'example.com, geosite:cn',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: ipsCtrl,
                      decoration: InputDecoration(
                        labelText: t.settingsRuleIps,
                        hintText: '1.1.1.1, 10.0.0.0/8',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: geositeCtrl,
                      decoration: InputDecoration(
                        labelText: t.settingsRuleGeosite,
                        hintText: 'cn, category-ads-all',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: geoipCtrl,
                      decoration: InputDecoration(
                        labelText: t.settingsRuleGeoip,
                        hintText: 'cn, private',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: portCtrl,
                      decoration: InputDecoration(
                        labelText: t.settingsRulePort,
                        hintText: '443, 1000-2000',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: protocolCtrl,
                      decoration: InputDecoration(
                        labelText: t.settingsRuleProtocol,
                        hintText: 'http, tls, bittorrent',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: networkCtrl,
                      decoration: InputDecoration(
                        labelText: t.settingsRuleNetwork,
                        hintText: 'tcp, udp',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(t.cancel),
                ),
                FilledButton(
                  onPressed: () {
                    List<String> split(String raw) => raw
                        .split(RegExp(r'[,;\s]+'))
                        .map((e) => e.trim())
                        .where((e) => e.isNotEmpty)
                        .toList();
                    final name = nameCtrl.text.trim().isEmpty
                        ? 'Rule'
                        : nameCtrl.text.trim();
                    final next = (existing ?? RoutingRule.create(name: name))
                        .copyWith(
                      name: name,
                      action: action,
                      domains: split(domainsCtrl.text),
                      ips: split(ipsCtrl.text),
                      geosite: split(geositeCtrl.text),
                      geoip: split(geoipCtrl.text),
                      port: portCtrl.text.trim(),
                      protocol: protocolCtrl.text.trim(),
                      network: networkCtrl.text.trim(),
                    );
                    Navigator.pop(ctx, next);
                  },
                  child: Text(t.actionSave),
                ),
              ],
            );
          },
        );
      },
    );
    nameCtrl.dispose();
    domainsCtrl.dispose();
    ipsCtrl.dispose();
    geositeCtrl.dispose();
    geoipCtrl.dispose();
    portCtrl.dispose();
    protocolCtrl.dispose();
    networkCtrl.dispose();
    if (saved == null) return;

    final rules = List<RoutingRule>.from(_prefs.rules);
    final idx = rules.indexWhere((r) => r.id == saved.id);
    if (idx >= 0) {
      rules[idx] = saved;
    } else {
      rules.add(saved);
    }
    await _set(_prefs.copyWith(rules: rules, manageRules: true));
  }

  Future<void> _removeRule(String id) async {
    final rules = _prefs.rules.where((r) => r.id != id).toList();
    await _set(_prefs.copyWith(rules: rules));
  }

  Future<void> _moveRule(int index, int delta) async {
    final next = index + delta;
    if (next < 0 || next >= _prefs.rules.length) return;
    final rules = List<RoutingRule>.from(_prefs.rules);
    final item = rules.removeAt(index);
    rules.insert(next, item);
    await _set(_prefs.copyWith(rules: rules));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return _SettingsScaffold(
      title: t.settingsRouting,
      child: Column(
        children: [
          SwitchListTile(
            title: Text(t.settingsManageRules),
            subtitle: Text(t.settingsManageRulesHint),
            value: _prefs.manageRules,
            onChanged: (v) => _set(_prefs.copyWith(manageRules: v)),
          ),
          ListTile(
            title: Text(t.settingsDomainStrategy),
            subtitle: Text(_prefs.domainStrategy),
            trailing: DropdownButton<String>(
              value: _prefs.domainStrategy,
              items: const [
                DropdownMenuItem(value: 'AsIs', child: Text('AsIs')),
                DropdownMenuItem(
                  value: 'IPIfNonMatch',
                  child: Text('IPIfNonMatch'),
                ),
                DropdownMenuItem(
                  value: 'IPOnDemand',
                  child: Text('IPOnDemand'),
                ),
              ],
              onChanged: (v) {
                if (v != null) _set(_prefs.copyWith(domainStrategy: v));
              },
            ),
          ),
          ListTile(
            title: Text(t.settingsRoutingRules),
            subtitle: Text(
              _prefs.rules.isEmpty
                  ? t.settingsRoutingRulesEmpty
                  : t.settingsRoutingRulesCount(_prefs.rules.length),
            ),
            trailing: IconButton(
              tooltip: t.settingsRuleAdd,
              onPressed: () => _editRule(),
              icon: const Icon(Icons.add),
            ),
          ),
          for (var i = 0; i < _prefs.rules.length; i++)
            ListTile(
              dense: true,
              leading: Checkbox(
                value: _prefs.rules[i].enabled,
                onChanged: (v) {
                  final rules = List<RoutingRule>.from(_prefs.rules);
                  rules[i] = rules[i].copyWith(enabled: v ?? false);
                  _set(_prefs.copyWith(rules: rules, manageRules: true));
                },
              ),
              title: Text(_prefs.rules[i].name),
              subtitle: Text(
                '${_prefs.rules[i].criteriaSummary} · ${_prefs.rules[i].action}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_upward, size: 18),
                    onPressed: i == 0 ? null : () => _moveRule(i, -1),
                  ),
                  IconButton(
                    icon: const Icon(Icons.arrow_downward, size: 18),
                    onPressed: i == _prefs.rules.length - 1
                        ? null
                        : () => _moveRule(i, 1),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    onPressed: () => _editRule(existing: _prefs.rules[i]),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18),
                    onPressed: () => _removeRule(_prefs.rules[i].id),
                  ),
                ],
              ),
            ),
          const Divider(height: 24),
          ListTile(
            title: Text(t.settingsGeoAssets),
            subtitle: Text(t.settingsGeoAssetsHint),
          ),
          for (final asset in _installedGeoAssets)
            ListTile(
              dense: true,
              leading: Icon(
                asset.isInstalled
                    ? Icons.check_circle_outline
                    : Icons.insert_drive_file_outlined,
              ),
              title: Text(asset.name),
              subtitle: Text(
                asset.isInstalled
                    ? t.settingsGeoAssetStored(
                        asset.name,
                        formatDataBytes(asset.sizeBytes ?? 0),
                      )
                    : t.settingsGeoAssetMissing,
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _geoSource,
              decoration: InputDecoration(
                labelText: t.settingsGeoSource,
                helperText: t.settingsGeoSourceHint,
                border: const OutlineInputBorder(),
              ),
              onSubmitted: _saveGeoSource,
              onEditingComplete: () => _saveGeoSource(_geoSource.text),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _geoUrl,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: t.settingsGeoUrl,
                hintText: t.settingsGeoUrlHint,
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.folder_open_outlined),
            title: Text(t.settingsGeoImportFile),
            onTap: _geoBusy ? null : () => _runGeoAction(_importGeoFile),
          ),
          ListTile(
            leading: const Icon(Icons.link_outlined),
            title: Text(t.settingsGeoImportUrl),
            onTap: _geoBusy ? null : () => _runGeoAction(_importGeoUrl),
          ),
          ListTile(
            leading: const Icon(Icons.download_outlined),
            title: Text(t.settingsGeoDownload),
            onTap: _geoBusy ? null : () => _runGeoAction(_downloadGeoAssets),
          ),
          if (_geoBusy)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LinearProgressIndicator(value: _geoProgressValue),
                  if (_geoProgressMessage != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      _geoProgressMessage!,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          if (_geoError != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                _geoError!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          if (_geoAssets.statusNote.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                _geoAssets.statusNote,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              t.settingsRoutingNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubscriptionPage extends StatefulWidget {
  const _SubscriptionPage({required this.store});
  final NetworkSettingsStore store;

  @override
  State<_SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<_SubscriptionPage> {
  late SubscriptionPrefs _prefs = widget.store.current.subscription;

  Future<void> _set(SubscriptionPrefs next) async {
    setState(() => _prefs = next);
    await widget.store.patch((s) => s.copyWith(subscription: next));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return _SettingsScaffold(
      title: t.settingsSubscription,
      child: Column(
        children: [
          SwitchListTile(
            title: Text(t.settingsSubAutoUpdate),
            value: _prefs.autoUpdate,
            onChanged: (v) => _set(_prefs.copyWith(autoUpdate: v)),
          ),
          SwitchListTile(
            title: Text(t.settingsSubAnnouncements),
            value: _prefs.showAnnouncements,
            onChanged: (v) => _set(_prefs.copyWith(showAnnouncements: v)),
          ),
          SwitchListTile(
            title: Text(t.settingsSubHwid),
            value: _prefs.sendHwid,
            onChanged: (v) => _set(_prefs.copyWith(sendHwid: v)),
          ),
          ListTile(
            title: Text(t.settingsSubUa),
            subtitle: Text(_prefs.userAgent),
            trailing: DropdownButton<String>(
              value: _prefs.userAgent,
              items: const [
                DropdownMenuItem(value: 'andvpn', child: Text('AndVPN')),
                DropdownMenuItem(value: 'default', child: Text('Default')),
                DropdownMenuItem(value: 'chrome', child: Text('Chrome')),
                DropdownMenuItem(value: 'safari', child: Text('Safari')),
                DropdownMenuItem(value: 'custom', child: Text('Custom')),
              ],
              onChanged: (v) {
                if (v != null) _set(_prefs.copyWith(userAgent: v));
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SpeedTestPage extends StatefulWidget {
  const _SpeedTestPage({required this.store});
  final NetworkSettingsStore store;

  @override
  State<_SpeedTestPage> createState() => _SpeedTestPageState();
}

class _SpeedTestPageState extends State<_SpeedTestPage> {
  late SpeedTestPrefs _prefs = widget.store.current.speedTest;

  Future<void> _set(SpeedTestPrefs next) async {
    setState(() => _prefs = next);
    await widget.store.patch((s) => s.copyWith(speedTest: next));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return _SettingsScaffold(
      title: t.settingsSpeedTest,
      child: Column(
        children: [
          ListTile(
            title: Text(t.settingsSpeedMethod),
            trailing: DropdownButton<String>(
              value: _prefs.method,
              items: [
                DropdownMenuItem(value: 'tcp', child: Text('TCP')),
                DropdownMenuItem(
                    value: 'connection', child: Text(t.connectProtocol)),
                DropdownMenuItem(value: 'icmp', child: Text('ICMP')),
              ],
              onChanged: (v) {
                if (v != null) _set(_prefs.copyWith(method: v));
              },
            ),
          ),
          ListTile(
            title: Text(t.settingsSpeedEndpoint),
            trailing: DropdownButton<String>(
              value: _prefs.endpointKey,
              items: const [
                DropdownMenuItem(value: 'cloudflare', child: Text('Cloudflare')),
                DropdownMenuItem(value: 'google', child: Text('Google')),
                DropdownMenuItem(value: 'baidu', child: Text('Baidu')),
              ],
              onChanged: (v) {
                if (v != null) _set(_prefs.copyWith(endpointKey: v));
              },
            ),
          ),
          ListTile(
            title: Text(t.settingsSpeedTimeout),
            subtitle: Text('${_prefs.timeoutSec}s'),
            trailing: SizedBox(
              width: 160,
              child: Slider(
                min: 1,
                max: 10,
                divisions: 9,
                value: _prefs.timeoutSec.toDouble().clamp(1, 10),
                onChanged: (v) => _set(_prefs.copyWith(timeoutSec: v.round())),
              ),
            ),
          ),
          ListTile(
            title: Text(t.settingsSpeedConcurrent),
            subtitle: Text('${_prefs.concurrent}'),
            trailing: SizedBox(
              width: 160,
              child: Slider(
                min: 1,
                max: 15,
                divisions: 14,
                value: _prefs.concurrent.toDouble().clamp(1, 15),
                onChanged: (v) => _set(_prefs.copyWith(concurrent: v.round())),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdvancedPage extends StatefulWidget {
  const _AdvancedPage({required this.store});
  final NetworkSettingsStore store;

  @override
  State<_AdvancedPage> createState() => _AdvancedPageState();
}

class _AdvancedPageState extends State<_AdvancedPage> {
  late AdvancedPrefs _prefs = widget.store.current.advanced;
  late final TextEditingController _port =
      TextEditingController(text: '${_prefs.proxySharePort}');

  @override
  void dispose() {
    _port.dispose();
    super.dispose();
  }

  Future<void> _set(AdvancedPrefs next) async {
    setState(() => _prefs = next);
    await widget.store.patch((s) => s.copyWith(advanced: next));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return _SettingsScaffold(
      title: t.settingsAdvanced,
      child: Column(
        children: [
          SwitchListTile(
            title: Text(t.settingsProxyShare),
            subtitle: Text(t.settingsProxyShareHint),
            value: _prefs.proxyShareEnabled,
            onChanged: (v) => _set(_prefs.copyWith(proxyShareEnabled: v)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _port,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: t.settingsProxySharePort,
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (v) {
                final n = int.tryParse(v.trim());
                if (n != null && n > 0 && n < 65536) {
                  _set(_prefs.copyWith(proxySharePort: n));
                }
              },
            ),
          ),
          SwitchListTile(
            title: Text(t.settingsOnDemand),
            subtitle: Text(t.settingsOnDemandHint),
            value: _prefs.onDemandEnabled,
            onChanged: (v) => _set(_prefs.copyWith(onDemandEnabled: v)),
          ),
        ],
      ),
    );
  }
}
