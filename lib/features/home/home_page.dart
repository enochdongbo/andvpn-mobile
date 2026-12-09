import 'dart:async';

import 'package:flutter/material.dart';

import '../../api/andvpn_api_client.dart';
import '../../l10n/app_localizations.dart';
import '../../models/andvpn_models.dart';
import '../../services/profile_store.dart';
import '../../services/session_heartbeat.dart';
import '../../services/traffic_format.dart';
import '../../vpn/vpn_engine.dart';
import '../../vpn/vpn_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.vpn,
    required this.store,
    required this.api,
  });

  final VpnService vpn;
  final ProfileStore store;
  final AndVpnApiClient api;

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

    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final active = widget.store.active;
        return Scaffold(
          appBar: AppBar(title: Text(t.appName)),
          body: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  t.homeTitle,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  t.homeHint,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  active == null
                      ? t.homeNoProfile
                      : '${active.displayLabel} · ${active.activeProtocol}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (connected) ...[
                  const SizedBox(height: 8),
                  Text(
                    t.homeHeartbeatOn,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _TrafficStrip(stats: _traffic, t: t),
                ],
                const Spacer(),
                Center(
                  child: Container(
                    width: 168,
                    height: 168,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: theme.colorScheme.primary.withValues(
                        alpha: connected ? 0.18 : 0.10,
                      ),
                      border: Border.all(
                        color: theme.colorScheme.primary.withValues(
                          alpha: connected ? 0.55 : 0.35,
                        ),
                        width: 2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      t.appName,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  t.stubVpn,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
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
              ],
            ),
          ),
        );
      },
    );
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

    final permitted = await widget.vpn.requestVpnPermission();
    if (!permitted) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(this.context).showSnackBar(
        SnackBar(content: Text(t.homeVpnPermissionDenied)),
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

      // MethodChannel end-to-end: engine → startTunnel → Android TUN (or iOS stub).
      final status = await widget.vpn.connect(
        protocol: protocol,
        config: entry?.config ?? '',
        endpoint: entry?.endpoint ?? '',
        port: entry?.port ?? 0,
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
                  rate: stats.available
                      ? formatRate(stats.rxRateBps)
                      : '—',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TrafficCell(
                  label: t.homeUpload,
                  total: formatDataBytes(stats.txBytes),
                  rate: stats.available
                      ? formatRate(stats.txRateBps)
                      : '—',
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
