import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../services/network_settings.dart';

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

  Future<void> _set(RoutingPrefs next) async {
    setState(() => _prefs = next);
    await widget.store.patch((s) => s.copyWith(routing: next));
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
          ListTile(
            leading: const Icon(Icons.link_outlined),
            title: Text(t.settingsGeoImportUrl),
            subtitle: Text(t.settingsGeoStubNote),
            enabled: false,
          ),
          ListTile(
            leading: const Icon(Icons.folder_open_outlined),
            title: Text(t.settingsGeoImportFile),
            subtitle: Text(t.settingsGeoStubNote),
            enabled: false,
          ),
          ListTile(
            leading: const Icon(Icons.download_outlined),
            title: Text(t.settingsGeoDownload),
            subtitle: Text(t.settingsGeoStubNote),
            enabled: false,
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
              items: const [
                DropdownMenuItem(value: 'tcp', child: Text('TCP')),
                DropdownMenuItem(value: 'connection', child: Text('Connection')),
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
