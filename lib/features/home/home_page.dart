import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../api/andvpn_api_client.dart';
import '../../l10n/app_localizations.dart';
import '../../models/andvpn_models.dart';
import '../../services/network_settings.dart';
import '../../services/profile_store.dart';
import '../../services/session_heartbeat.dart';
import '../../services/traffic_format.dart';
import '../../theme/andvpn_theme.dart';
import '../../vpn/vpn_engine.dart';
import '../../vpn/vpn_service.dart';
import '../../widgets/brand_mark.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.vpn,
    required this.store,
    required this.api,
    required this.networkSettings,
    this.onOpenProfiles,
  });

  final VpnService vpn;
  final ProfileStore store;
  final AndVpnApiClient api;
  final NetworkSettingsStore networkSettings;
  final VoidCallback? onOpenProfiles;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _busy = false;
  String? _sessionToken;
  TrafficStats _traffic = TrafficStats.zero;
  Timer? _trafficTimer;
  late final SessionHeartbeat _heartbeat = SessionHeartbeat(widget.api);

  @override
  void dispose() {
    _trafficTimer?.cancel();
    _heartbeat.stop();
    super.dispose();
  }

  String _protocolOf(AndVpnConfig active) {
    final p = active.activeProtocol.trim();
    return p.isEmpty ? 'V2RAY' : p;
  }

  void _startTrafficPoll() {
    _trafficTimer?.cancel();
    _trafficTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      unawaited(_refreshTraffic());
    });
    unawaited(_refreshTraffic());
  }

  void _stopTrafficPoll() {
    _trafficTimer?.cancel();
    _trafficTimer = null;
    if (mounted) setState(() => _traffic = TrafficStats.zero);
  }

  Future<void> _refreshTraffic() async {
    try {
      final raw = await widget.vpn.trafficStats();
      if (!mounted) return;
      setState(() => _traffic = TrafficStats.fromNative(raw));
    } catch (_) {
      /* keep last */
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final connected = _sessionToken != null;
    final net = widget.networkSettings.current;

    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final active = widget.store.active;
        return Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const BrandMark(size: 36),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.appName,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            Text(
                              t.tagline,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    connected
                        ? t.homeConnected
                        : (_busy ? t.homeConnecting : t.homeReady),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: widget.onOpenProfiles,
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              active == null
                                  ? t.homeNoProfile
                                  : '${active.displayLabel} · ${_protocolOf(active)}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_right,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (connected) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _Chip(
                          label: t.homeHeartbeatOn,
                          color: AndVpnTheme.success,
                        ),
                        if (net.tunnel.killSwitch)
                          _Chip(label: t.settingsKillSwitch),
                        if (net.tunnel.enforceRoutes)
                          _Chip(label: t.settingsEnforceRoutes),
                        if (net.dns.applyToV2Ray) _Chip(label: 'DNS'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _TrafficStrip(stats: _traffic, t: t),
                  ],
                  const Spacer(),
                  Center(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      width: 196,
                      height: 196,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            theme.colorScheme.primary.withValues(
                              alpha: connected ? 0.28 : 0.14,
                            ),
                            theme.colorScheme.primary.withValues(alpha: 0.04),
                          ],
                        ),
                        border: Border.all(
                          color: theme.colorScheme.primary.withValues(
                            alpha: connected ? 0.65 : 0.32,
                          ),
                          width: connected ? 3 : 2,
                        ),
                        boxShadow: connected
                            ? [
                                BoxShadow(
                                  color: theme.colorScheme.primary
                                      .withValues(alpha: 0.22),
                                  blurRadius: 28,
                                  spreadRadius: 2,
                                ),
                              ]
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          BrandMark(size: connected ? 64 : 56, radius: 14),
                          const SizedBox(height: 10),
                          Text(
                            t.appName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _tunnelFootnote(t),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 48,
                    child: FilledButton(
                      onPressed: _busy ? null : () => _onConnect(context),
                      child: _busy
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              connected ? t.homeDisconnect : t.homeConnect,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  bool get _isIos => !kIsWeb && Platform.isIOS;

  String _tunnelFootnote(AppLocalizations t) {
    if (_isIos) return t.stubVpnIos;
    if (!kIsWeb && Platform.isAndroid) return t.stubVpnAndroid;
    return t.stubVpn;
  }

  Future<void> _onConnect(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final active = widget.store.active;

    if (_sessionToken != null && active != null) {
      setState(() => _busy = true);
      _heartbeat.stop();
      _stopTrafficPoll();
      try {
        await widget.api.endSession(
          sessionToken: _sessionToken!,
          deviceId: active.deviceId,
        );
      } catch (_) {/* best-effort */}
      try {
        await widget.vpn.disconnect(protocol: _protocolOf(active));
      } catch (_) {/* best-effort */}
      if (!mounted) return;
      setState(() {
        _sessionToken = null;
        _busy = false;
      });
      return;
    }

    if (active == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.homeNoProfile)),
      );
      return;
    }

    setState(() => _busy = true);
    final protocol = _protocolOf(active);
    final entry = active.preferredProtocol;
    final extras = widget.networkSettings.current.toTunnelExtras();

    final permitted = await widget.vpn.requestVpnPermission();
    if (!permitted) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(this.context).showSnackBar(
        SnackBar(
          content: Text(
            _isIos ? t.homeIosNePending : t.homeVpnPermissionDenied,
          ),
        ),
      );
      return;
    }

    String? sessionToken;
    try {
      final session = await widget.api.startSession(
        deviceId: active.deviceId,
        protocol: protocol,
        deviceToken: active.connection.fetchToken,
      );
      sessionToken = session.sessionToken;

      final status = await widget.vpn.connect(
        protocol: protocol,
        config: entry?.config ?? '',
        endpoint: entry?.endpoint ?? '',
        port: entry?.port ?? 0,
        extras: extras,
      );

      if (status.state != VpnConnState.connected) {
        throw StateError(status.message ?? 'Native tunnel not connected');
      }

      final interval = active.connection.heartbeatInterval;
      _heartbeat.start(session.sessionToken, intervalSecs: interval);
      _startTrafficPoll();

      if (!mounted) return;
      setState(() => _sessionToken = session.sessionToken);
      if (!mounted) return;
      ScaffoldMessenger.of(this.context).showSnackBar(
        SnackBar(content: Text(t.homeSessionOk)),
      );
    } catch (e) {
      _heartbeat.stop();
      _stopTrafficPoll();
      if (sessionToken != null) {
        try {
          await widget.api.endSession(
            sessionToken: sessionToken,
            deviceId: active.deviceId,
          );
        } catch (_) {/* best-effort */}
      }
      try {
        await widget.vpn.disconnect(protocol: protocol);
      } catch (_) {/* best-effort */}
      if (!mounted) return;
      ScaffoldMessenger.of(this.context).showSnackBar(
        SnackBar(content: Text('${t.homeSessionFail}: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, this.color});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = color ?? theme.colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: c,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _TrafficStrip extends StatelessWidget {
  const _TrafficStrip({required this.stats, required this.t});

  final TrafficStats stats;
  final AppLocalizations t;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stubNote = !stats.available;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            t.homeTraffic,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          if (stubNote) ...[
            const SizedBox(height: 4),
            Text(
              t.homeTrafficStub,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _TrafficCell(
                  label: t.homeDownload,
                  total: formatDataBytes(stats.rxBytes),
                  rate: stats.available ? formatRate(stats.rxRateBps) : '—',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TrafficCell(
                  label: t.homeUpload,
                  total: formatDataBytes(stats.txBytes),
                  rate: stats.available ? formatRate(stats.txRateBps) : '—',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrafficCell extends StatelessWidget {
  const _TrafficCell({
    required this.label,
    required this.total,
    required this.rate,
  });

  final String label;
  final String total;
  final String rate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          total,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          rate,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
