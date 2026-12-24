import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../api/andvpn_api_client.dart';
import '../../config/api_config.dart';
import '../../config/app_version.dart';
import '../../l10n/app_localizations.dart';
import '../../models/andvpn_models.dart';
import '../../services/network_settings.dart';
import '../../services/profile_store.dart';
import '../../services/session_heartbeat.dart';
import '../../services/traffic_format.dart';
import '../../services/vpn_errors.dart';
import '../../services/vpn_fallback.dart';
import '../../theme/andvpn_theme.dart';
import '../../vpn/vpn_engine.dart';
import '../../vpn/vpn_service.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/subscription_card.dart';
import 'profile_picker_sheet.dart';
import 'protocol_picker_sheet.dart';
import 'server_picker_sheet.dart';

/// Connect tab — desktop ConnectView layout hierarchy.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.vpn,
    required this.store,
    required this.api,
    required this.networkSettings,
    this.onOpenProfiles,
    this.onOpenServers,
    this.onAddProfile,
    this.onScanQr,
  });

  final VpnService vpn;
  final ProfileStore store;
  final AndVpnApiClient api;
  final NetworkSettingsStore networkSettings;
  final VoidCallback? onOpenProfiles;
  final VoidCallback? onOpenServers;
  final ValueChanged<BuildContext>? onAddProfile;
  final ValueChanged<BuildContext>? onScanQr;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _busy = false;
  bool _tunnelConnected = false;
  int _sessionGeneration = 0;
  String? _sessionToken;
  String? _connectFailure;
  String? _connectFailureDeviceId;
  String? _connectFailureProtocol;
  String? _connectFailureServerId;
  bool _tunnelConnectAttempted = false;

  /// Completed by the Cancel button while a connection is being made.
  Completer<VpnStatus>? _cancelConnect;
  TrafficStats _traffic = TrafficStats.zero;
  Timer? _trafficTimer;
  Timer? _durationTimer;
  DateTime? _connectedAt;
  Duration _sessionDuration = Duration.zero;
  late final SessionHeartbeat _heartbeat = SessionHeartbeat(widget.api);

  @override
  void initState() {
    super.initState();
    widget.store.onForceDisconnect = _forceDisconnect;
  }

  @override
  void dispose() {
    _cancel(); // releases the connect time limit if one is still running
    _sessionGeneration++;
    if (widget.store.onForceDisconnect == _forceDisconnect) {
      widget.store.onForceDisconnect = null;
    }
    _trafficTimer?.cancel();
    _durationTimer?.cancel();
    _heartbeat.stop();
    super.dispose();
  }

  Future<void> _forceDisconnect() async {
    final active = widget.store.active;
    final token = _sessionToken;
    _sessionToken = null;
    _sessionGeneration++;
    _heartbeat.stop();
    _stopTrafficPoll();
    _stopDurationTick();
    _setTunnelFlag(false);
    if (active != null) {
      try {
        await widget.vpn.disconnect(protocol: _protocolOf(active));
      } catch (_) {/* best-effort */}
    }
    if (token != null && active != null) {
      unawaited(_endSession(token, active.deviceId));
    }
    if (mounted) {
      setState(() {
        _tunnelConnected = false;
        _sessionToken = null;
        _connectFailure = null;
        _busy = false;
      });
    } else {
      _tunnelConnected = false;
      _sessionToken = null;
      _connectFailure = null;
      _busy = false;
    }
  }

  void _setTunnelFlag(bool up) => widget.store.setTunnelUp(up);

  void _startDurationTick() {
    _connectedAt = DateTime.now();
    _sessionDuration = Duration.zero;
    _durationTimer?.cancel();
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final start = _connectedAt;
      if (start == null || !mounted) return;
      setState(() => _sessionDuration = DateTime.now().difference(start));
    });
  }

  void _stopDurationTick() {
    _durationTimer?.cancel();
    _durationTimer = null;
    _connectedAt = null;
    if (mounted) setState(() => _sessionDuration = Duration.zero);
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (h > 0) return '$h:$m:$s';
    return '$m:$s';
  }

  AndVpnServerInfo? _currentServer(AndVpnConfig? active) {
    if (active == null || active.servers.isEmpty) return null;
    for (final s in active.servers) {
      if (s.isCurrent) return s;
    }
    return active.servers.first;
  }

  Future<void> _pickProfile(BuildContext context) async {
    final id = await showProfilePickerSheet(context, store: widget.store);
    if (id == null) return;
    await widget.store.select(id);
  }

  Future<void> _pickProtocol(BuildContext context, AndVpnConfig active) async {
    final auto = widget.networkSettings.current.tunnel.autoSwitch;
    final next = await showProtocolPickerSheet(
      context,
      profile: active,
      automatic: auto,
    );
    if (next == null || !mounted) return;
    final wantAuto = next == automaticChoice;
    await widget.networkSettings.patch(
      (s) => s.copyWith(tunnel: s.tunnel.copyWith(autoSwitch: wantAuto)),
    );
    if (!mounted) return;
    setState(() {});
    if (wantAuto) return;
    if (next == _protocolOf(active).toUpperCase()) return;
    final reconnect = _tunnelConnected;
    if (reconnect) await _onConnect(this.context); // disconnects
    if (!mounted) return;
    await widget.store.setActiveProtocol(active.deviceId, next);
    if (reconnect && mounted) await _onConnect(this.context);
  }

  Future<void> _pickServer(BuildContext context, AndVpnConfig active) async {
    if (active.servers.isEmpty) {
      widget.onOpenServers?.call();
      return;
    }
    final current = _currentServer(active)?.id;
    final id = await showServerPickerSheet(
      context,
      servers: active.servers,
      selectedId: current,
    );
    if (id == null) return;
    await widget.store.selectServer(active.deviceId, id);
  }

  String _protocolOf(AndVpnConfig active) {
    final preferred = active.preferredProtocol?.protocol.trim();
    if (preferred != null && preferred.isNotEmpty) return preferred;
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
    } catch (_) {/* keep last */}
  }

  bool get _isIos => !kIsWeb && Platform.isIOS;

  String _statusHint(AppLocalizations t, bool connected) {
    if (_isIos) return t.homeIosUnavailable;
    if (connected) return t.homeProtected;
    return _busy ? t.homeConnectingHint : t.homeTapToConnect;
  }

  void _cancel() {
    final cancel = _cancelConnect;
    if (cancel != null && !cancel.isCompleted) {
      cancel.complete(
        const VpnStatus(state: VpnConnState.disconnected),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final connected = _tunnelConnected;
    final net = widget.networkSettings.current;

    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final active = widget.store.active;
        final blocked = active == null && !connected;
        final using = active == null ? '' : protocolName(_protocolOf(active));
        final statusLabel = connected
            ? '${t.homeConnected} · $using'
            : _busy
                ? '${t.homeConnecting} $using'
                : t.homeReady;
        final v2rayWithoutDefaultRoute = connected &&
            active != null &&
            _protocolOf(active).toUpperCase() == 'V2RAY' &&
            !net.tunnel.enforceRoutes;
        final statusSub = v2rayWithoutDefaultRoute
            ? t.homeConnectedNoDefaultRoute
            : active == null && !connected
                ? t.homeImportHint
                : _statusHint(t, connected);

        return Scaffold(
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(minHeight: constraints.maxHeight - 26),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // brand-row
                        Row(
                          children: [
                            const BrandMark(size: 28),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                t.appName,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: t.importScanTitle,
                              onPressed: widget.onScanQr == null
                                  ? null
                                  : () => widget.onScanQr!(context),
                              icon: const Icon(Icons.qr_code_scanner),
                            ),
                            IconButton(
                              tooltip: t.importTitle,
                              onPressed: widget.onAddProfile == null
                                  ? null
                                  : () => widget.onAddProfile!(context),
                              icon: const Icon(Icons.add),
                            ),
                          ],
                        ),
                        // tagline-row + profile pill
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                t.tagline,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            if (active != null)
                              InkWell(
                                onTap: () => _pickProfile(context),
                                borderRadius: BorderRadius.circular(999),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: theme.colorScheme.outline
                                          .withValues(alpha: 0.45),
                                    ),
                                    color: theme.colorScheme.surface,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ConstrainedBox(
                                        constraints:
                                            const BoxConstraints(maxWidth: 120),
                                        child: Text(
                                          active.displayLabel,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.labelLarge
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      Icon(
                                        Icons.expand_more,
                                        size: 18,
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Text(
                          statusLabel,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          statusSub,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Center(
                          child: _ConnectOrb(
                            connected: connected,
                            busy: _busy,
                            blocked: blocked,
                            label: connected
                                ? t.homeDisconnect
                                : t.homeConnect,
                            onPressed: (_busy || blocked)
                                ? null
                                : () => _onConnect(context),
                          ),
                        ),
                        if (_busy && _cancelConnect != null)
                          Center(
                            child: TextButton(
                              onPressed: _cancel,
                              child: Text(t.cancel),
                            ),
                          ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _SelectorChip(
                                label: t.connectProtocol,
                                value: active == null
                                    ? '—'
                                    : net.tunnel.autoSwitch
                                        ? '${t.protocolAutoShort} · ${protocolName(_protocolOf(active))}'
                                        : protocolName(_protocolOf(active)),
                                onTap: active == null
                                    ? () => widget.onAddProfile?.call(context)
                                    : () => _pickProtocol(context, active),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _SelectorChip(
                                label: t.connectServer,
                                value: active == null
                                    ? '—'
                                    : (_currentServer(active)?.name ??
                                        t.serversPrimaryPlaceholder),
                                onTap: active == null
                                    ? () => widget.onOpenServers?.call()
                                    : () => _pickServer(context, active),
                              ),
                            ),
                          ],
                        ),
                        if (connected ||
                            net.tunnel.killSwitch ||
                            net.dns.applyToV2Ray ||
                            net.routing.manageRules) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (connected)
                                _Chip(
                                  label: t.homeHeartbeatOn,
                                  color: AndVpnTheme.success,
                                ),
                              if (net.tunnel.killSwitch)
                                _Chip(label: t.settingsKillSwitch),
                              if (net.dns.applyToV2Ray)
                                _Chip(label: t.connectDnsChip),
                              if (net.routing.manageRules)
                                _Chip(label: t.connectRoutingChip),
                            ],
                          ),
                        ],
                        if (active != null &&
                            _connectFailure != null &&
                            _connectFailureDeviceId == active.deviceId &&
                            _connectFailureProtocol == _protocolOf(active) &&
                            _connectFailureServerId ==
                                _currentServer(active)?.id &&
                            shouldOfferV2RayFallback(
                              protocol: _protocolOf(active),
                              message: _connectFailure!,
                              configuredProtocols: active.protocolIds,
                            )) ...[
                          const SizedBox(height: 8),
                          Center(
                            child: TextButton(
                              onPressed: _busy
                                  ? null
                                  : () async {
                                      await widget.store.setActiveProtocol(
                                        active.deviceId,
                                        'V2RAY',
                                      );
                                      if (!context.mounted) return;
                                      if (!connected) {
                                        await _onConnect(context);
                                      }
                                    },
                              child: Text(t.connectSwitchToV2Ray),
                            ),
                          ),
                        ],
                        if (connected) ...[
                          const SizedBox(height: 12),
                          _TrafficStrip(
                            stats: _traffic,
                            t: t,
                            durationLabel: _formatDuration(_sessionDuration),
                          ),
                        ],
                        const SizedBox(height: 16),
                        SubscriptionCard(
                          profileName: active?.displayLabel,
                          expiresAt: active?.expiresAt,
                          onImport: widget.onAddProfile == null
                              ? null
                              : () => widget.onAddProfile!(context),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            TextButton(
                              onPressed: () async {
                                final ok = await widget.vpn.platform
                                    .openExternal(ApiConfig.privacyUrl);
                                if (!context.mounted || ok) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(ApiConfig.privacyUrl),
                                  ),
                                );
                              },
                              child: Text(t.connectPrivacy),
                            ),
                            const Spacer(),
                            Text(
                              'AndVPN Mobile v${AppVersion.current}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  /// In Automatic, [tried] holds the types that already got no answer and
  /// [firstChoice] the one to restore if none of them works.
  Future<void> _onConnect(
    BuildContext context, {
    Set<String> tried = const {},
    String? firstChoice,
  }) async {
    final t = AppLocalizations.of(context);
    final active = widget.store.active;

    if (_tunnelConnected && active != null) {
      setState(() => _busy = true);
      _heartbeat.stop();
      _stopTrafficPoll();
      _stopDurationTick();
      _setTunnelFlag(false);
      final sessionToken = _sessionToken;
      _sessionToken = null;
      _sessionGeneration++;
      try {
        await widget.vpn.disconnect(protocol: _protocolOf(active));
      } catch (_) {/* best-effort */}
      if (sessionToken != null) {
        unawaited(_endSession(sessionToken, active.deviceId));
      }
      if (!mounted) return;
      setState(() {
        _tunnelConnected = false;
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
    _connectFailure = null;
    _connectFailureDeviceId = null;
    _connectFailureProtocol = null;
    _connectFailureServerId = null;
    _tunnelConnectAttempted = false;
    _setTunnelFlag(true);
    final entry = active.preferredProtocol;
    final protocol = _protocolOf(active);
    final sessionGeneration = ++_sessionGeneration;
    final extras = widget.networkSettings.current.toTunnelExtras();

    final permitted = await widget.vpn.requestVpnPermission();
    if (!permitted) {
      _setTunnelFlag(false);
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

    final triedNow = {...tried, protocol.toUpperCase()};
    final nextProtocol = widget.networkSettings.current.tunnel.autoSwitch
        ? nextAutoProtocol(
            configuredProtocols: active.protocolIds,
            tried: triedNow,
          )
        : null;
    final canSwitch = nextProtocol != null;
    var switching = false;
    var cancelled = false;
    final cancel = Completer<VpnStatus>();
    setState(() => _cancelConnect = cancel);

    try {
      _tunnelConnectAttempted = true;
      final attempt = widget.vpn.connect(
        protocol: protocol,
        config: entry?.config ?? '',
        endpoint: entry?.endpoint ?? '',
        port: entry?.port ?? 0,
        extras: extras,
      );
      // Never wait without an end, whatever the native engine does.
      final status = await Future.any([attempt, cancel.future]).timeout(
        canSwitch ? kFallbackPatience : kConnectLimit,
        onTimeout: () => throw StateError(t.connectNoAnswer),
      );
      if (cancel.isCompleted) {
        cancelled = true;
        throw StateError(t.connectCancelled);
      }

      if (status.state != VpnConnState.connected) {
        throw StateError(status.message ?? 'Native tunnel not connected');
      }

      _startTrafficPoll();
      _startDurationTick();

      if (!mounted) return;
      setState(() {
        _sessionToken = null;
        _tunnelConnected = true;
      });
      unawaited(_startSessionTracking(active, protocol, sessionGeneration));
      if (!mounted) return;
      ScaffoldMessenger.of(this.context).showSnackBar(
        SnackBar(
          content: Text(
            firstChoice == null
                ? t.homeSessionOk
                : t.connectSwitched.replaceAll('{name}', protocolName(protocol)),
          ),
        ),
      );
    } catch (e) {
      _heartbeat.stop();
      _stopTrafficPoll();
      _stopDurationTick();
      _setTunnelFlag(false);
      _tunnelConnected = false;
      try {
        await widget.vpn.disconnect(protocol: protocol);
      } catch (_) {/* best-effort */}
      if (!mounted) return;
      final rawMessage = e is StateError ? e.message : e.toString();
      final errorMessage = friendlyConnectError(rawMessage, t);
      switching = !cancelled && canSwitch && isBlockedFailure(rawMessage);
      if (_tunnelConnectAttempted && !switching && !cancelled) {
        setState(() {
          _connectFailure = errorMessage;
          _connectFailureDeviceId = active.deviceId;
          _connectFailureProtocol = protocol;
          _connectFailureServerId = _currentServer(active)?.id;
        });
      }
      ScaffoldMessenger.of(this.context).showSnackBar(
        SnackBar(
          content: Text(
            cancelled
                ? t.connectCancelled
                : switching
                    ? t.connectTryingAnotherWay
                    : firstChoice != null
                        ? t.connectAllBlocked
                        : '${t.homeSessionFail}: $errorMessage',
          ),
        ),
      );
    } finally {
      _cancelConnect = null;
      // Stay busy while switching, so a tap cannot start a second connection.
      if (mounted && !switching) setState(() => _busy = false);
    }

    if (switching) {
      await widget.store.setActiveProtocol(active.deviceId, nextProtocol!);
      if (!mounted) return;
      await _onConnect(
        this.context,
        tried: triedNow,
        firstChoice: firstChoice ?? protocol,
      );
    } else if (firstChoice != null && !_tunnelConnected) {
      // Nothing worked, so the choice was not the problem: put it back.
      await widget.store.setActiveProtocol(active.deviceId, firstChoice);
    }
  }

  Future<void> _startSessionTracking(
    AndVpnConfig active,
    String protocol,
    int generation,
  ) async {
    final deviceToken = active.connection.fetchToken?.trim();
    if (deviceToken == null || deviceToken.isEmpty) return;

    try {
      final session = await widget.api.startSession(
        deviceId: active.deviceId,
        protocol: protocol,
        deviceToken: deviceToken,
      );
      if (!mounted || generation != _sessionGeneration || !_tunnelConnected) {
        await _endSession(session.sessionToken, active.deviceId);
        return;
      }
      _sessionToken = session.sessionToken;
      _heartbeat.start(
        session.sessionToken,
        intervalSecs: active.connection.heartbeatInterval,
      );
    } catch (error) {
      debugPrint(
        'AndVPN session start failed; continuing with VPN connection: $error',
      );
    }
  }

  Future<void> _endSession(String token, String deviceId) async {
    try {
      await widget.api.endSession(sessionToken: token, deviceId: deviceId);
    } catch (error) {
      debugPrint(
        'AndVPN session end failed; tunnel is already disconnected: $error',
      );
    }
  }
}

class _ConnectOrb extends StatelessWidget {
  const _ConnectOrb({
    required this.connected,
    required this.busy,
    required this.blocked,
    required this.label,
    required this.onPressed,
  });

  final bool connected;
  final bool busy;
  final bool blocked;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final Color fill = connected
        ? const Color(0xFF15803D)
        : AndVpnTheme.primary;
    final Color fillEnd = connected
        ? const Color(0xFF166534)
        : AndVpnTheme.primaryDark;
    final glow = connected
        ? const Color(0xFF22C55E)
        : AndVpnTheme.primary;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: blocked ? 0.55 : 1,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: 148,
            height: 148,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [fill, fillEnd],
              ),
              boxShadow: [
                BoxShadow(
                  color: glow.withValues(alpha: busy ? 0.28 : 0.22),
                  blurRadius: busy ? 28 : 18,
                  spreadRadius: busy ? 6 : 4,
                ),
              ],
            ),
            alignment: Alignment.center,
            child: busy
                ? const SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      letterSpacing: 0.2,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _SelectorChip extends StatelessWidget {
  const _SelectorChip({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: theme.colorScheme.outline.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label.toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.expand_more,
                size: 20,
                color: theme.colorScheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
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
        color: theme.colorScheme.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: theme.colorScheme.outline.withValues(alpha: 0.4)),
      ),
      child: Text(
        label.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          color: c,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
          fontSize: 10,
        ),
      ),
    );
  }
}

class _TrafficStrip extends StatelessWidget {
  const _TrafficStrip({
    required this.stats,
    required this.t,
    required this.durationLabel,
  });

  final TrafficStats stats;
  final AppLocalizations t;
  final String durationLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final note = !stats.available
        ? t.homeTrafficStub
        : stats.rxTodayBytes == null ||
                stats.txTodayBytes == null ||
                stats.rxPackets == null ||
                stats.txPackets == null
            ? t.homeTrafficDetailsNote
            : '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.4),
        ),
        color: theme.colorScheme.surface.withValues(alpha: 0.9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  t.homeTraffic,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${t.connectDuration} $durationLabel',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (note.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              note,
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
                  label: '↓ ${t.connectReceived}',
                  total: stats.available
                      ? formatDataBytes(stats.rxBytes)
                      : '—',
                  rate: stats.available ? formatRate(stats.rxRateBps) : '—',
                  details: [
                    '${t.connectToday}: ${_optionalBytes(stats.rxTodayBytes)}',
                    '${t.connectPackets}: ${_optionalCount(stats.rxPackets)}',
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TrafficCell(
                  label: '↑ ${t.connectSent}',
                  total: stats.available
                      ? formatDataBytes(stats.txBytes)
                      : '—',
                  rate: stats.available ? formatRate(stats.txRateBps) : '—',
                  details: [
                    '${t.connectToday}: ${_optionalBytes(stats.txTodayBytes)}',
                    '${t.connectPackets}: ${_optionalCount(stats.txPackets)}',
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _optionalBytes(int? bytes) =>
      stats.available && bytes != null ? formatDataBytes(bytes) : '—';

  String _optionalCount(int? count) =>
      stats.available && count != null ? count.toString() : '—';
}

class _TrafficCell extends StatelessWidget {
  const _TrafficCell({
    required this.label,
    required this.total,
    required this.rate,
    required this.details,
  });

  final String label;
  final String total;
  final String rate;
  final List<String> details;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Text(
              rate,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          total,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        for (final detail in details)
          Text(
            detail,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}
