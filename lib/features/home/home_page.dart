import 'package:flutter/foundation.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import '../../api/andvpn_api_client.dart';
import '../../l10n/app_localizations.dart';
import '../../models/andvpn_models.dart';
import '../../services/profile_refresh.dart';
import '../../services/network_settings.dart';
import '../../services/profile_store.dart';
import '../../services/session_heartbeat.dart';
import '../../services/traffic_format.dart';
import '../../services/usage_history.dart';
import '../../services/vpn_errors.dart';
import '../../services/vpn_fallback.dart';
import '../../theme/andvpn_theme.dart';
import '../../vpn/vpn_engine.dart';
import '../../vpn/vpn_service.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/subscription_card.dart';
import '../../widgets/usage_card.dart';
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
    this.usage,
    this.onOpenProfiles,
    this.onOpenServers,
    this.onAddProfile,
    this.onScanQr,
  });

  final VpnService vpn;
  final ProfileStore store;
  final AndVpnApiClient api;
  final NetworkSettingsStore networkSettings;
  final UsageHistory? usage;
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
  late final UsageHistory _usage = widget.usage ?? UsageHistory();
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
      final stats = TrafficStats.fromNative(raw);
      final active = widget.store.active;
      if (stats.available && active != null) {
        _usage.record(
          active.deviceId,
          received: stats.rxBytes,
          sent: stats.txBytes,
        );
      }
      setState(() => _traffic = stats);
    } catch (_) {/* keep last */}
  }

  String _statusHint(AppLocalizations t, bool connected) {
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
        final status = connected
            ? t.homeConnectedWith.replaceAll('{name}', using)
            : _busy
                ? t.homeConnectingWith.replaceAll('{name}', using)
                : t.homeReady;
        final needsRoute = connected &&
            active != null &&
            _protocolOf(active).toUpperCase() == 'V2RAY' &&
            !net.tunnel.enforceRoutes;
        final hint = needsRoute
            ? t.homeConnectedNoDefaultRoute
            : active == null && !connected
                ? t.homeImportHint
                : _statusHint(t, connected);

        final header = Row(
          children: [
            const BrandMark(size: 30),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                t.appName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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
            // Its icon lines up with the edge of the cards below.
            IconButton(
              padding: EdgeInsets.zero,
              alignment: AlignmentDirectional.centerEnd,
              tooltip: t.importTitle,
              onPressed: widget.onAddProfile == null
                  ? null
                  : () => widget.onAddProfile!(context),
              icon: const Icon(Icons.add),
            ),
          ],
        );

        final connect = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              status,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              hint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 28),
            Center(
              child: _ConnectOrb(
                connected: connected,
                busy: _busy,
                blocked: blocked,
                label: _busy
                    ? t.cancel
                    : connected
                        ? t.homeDisconnect
                        : t.homeConnect,
                onPressed: blocked
                    ? null
                    : _busy
                        ? (_cancelConnect == null ? null : _cancel)
                        : () => _onConnect(context),
              ),
            ),
            const SizedBox(height: 28),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _SelectorBox(
                      label: t.connectProtocol,
                      value: active == null
                          ? '—'
                          : net.tunnel.autoSwitch
                              ? t.protocolAuto
                              : using,
                      onTap: _busy
                          ? null
                          : active == null
                              ? () => widget.onAddProfile?.call(context)
                              : () => _pickProtocol(context, active),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SelectorBox(
                      label: t.connectServer,
                      value: active == null
                          ? '—'
                          : (_currentServer(active)?.name ??
                              t.serversPrimaryPlaceholder),
                      onTap: _busy
                          ? null
                          : active == null
                              ? () => widget.onOpenServers?.call()
                              : () => _pickServer(context, active),
                    ),
                  ),
                ],
              ),
            ),
            if (active != null &&
                _connectFailure != null &&
                _connectFailureDeviceId == active.deviceId &&
                _connectFailureProtocol == _protocolOf(active) &&
                _connectFailureServerId == _currentServer(active)?.id &&
                shouldOfferV2RayFallback(
                  protocol: _protocolOf(active),
                  message: _connectFailure!,
                  configuredProtocols: active.protocolIds,
                ))
              Center(
                child: TextButton(
                  onPressed: _busy
                      ? null
                      : () async {
                          await widget.store
                              .setActiveProtocol(active.deviceId, 'V2RAY');
                          if (!context.mounted || connected) return;
                          await _onConnect(context);
                        },
                  child: Text(t.connectSwitchToV2Ray),
                ),
              ),
          ],
        );

        final details = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (active != null) ...[
              UsageCard(
                history: _usage,
                profileId: active.deviceId,
                live: connected ? _traffic : null,
                duration: _formatDuration(_sessionDuration),
              ),
              const SizedBox(height: 10),
            ],
            SubscriptionCard(
              profileName: active?.displayLabel,
              expiresAt: active?.expiresAt,
              onTap: active == null ? null : () => _pickProfile(context),
              onImport: widget.onAddProfile == null
                  ? null
                  : () => widget.onAddProfile!(context),
            ),
          ],
        );

        return Scaffold(
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, box) {
                // Tablets and phones on their side use the width instead of
                // one long, narrow column.
                final wide = box.maxWidth >= 640;
                final side = box.maxWidth >= 900 ? 40.0 : 16.0;
                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(side, 8, side, 16),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight - 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        header,
                        if (wide)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Row(
                              children: [
                                Expanded(child: connect),
                                SizedBox(width: side + 8),
                                Expanded(child: details),
                              ],
                            ),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: connect,
                          ),
                        if (wide) const SizedBox(height: 40) else details,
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

  /// Says why the VPN could not be set up, with a way to try again.
  void _explainNoPermission(AppLocalizations t, String? problem) {
    final simulator = problem == 'simulator';
    final android = defaultTargetPlatform == TargetPlatform.android;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 10),
        showCloseIcon: true,
        content: Text(switch (problem) {
          'simulator' => t.vpnSimulator,
          'failed' => t.vpnSetupFailed,
          _ => android ? t.vpnAllowAndroid : t.vpnAllowIos,
        }),
        // Trying again cannot help in the Simulator.
        action: simulator
            ? null
            : SnackBarAction(
                label: t.releasesRetry,
                onPressed: () {
                  if (mounted) _onConnect(context);
                },
              ),
      ),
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
      await _refreshTraffic(); // count the last few seconds too
      unawaited(_usage.save());
      if (!mounted) return;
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
    var entry = active.preferredProtocol;
    final protocol = _protocolOf(active);
    final sessionGeneration = ++_sessionGeneration;
    final extras = widget.networkSettings.current.toTunnelExtras();

    final permitted = await widget.vpn.requestVpnPermission();
    if (!permitted) {
      _setTunnelFlag(false);
      if (!mounted) return;
      setState(() => _busy = false);
      _explainNoPermission(t, widget.vpn.permissionProblem);
      return;
    }

    // Profiles are fetched once, at import. An older one can lack the sign-in
    // details the site has added since, so ask again before giving up on it.
    if (lacksSignIn(protocol, entry)) {
      final fresh = await fetchAgain(widget.api, active);
      if (fresh != null) {
        await widget.store.upsert(fresh);
        entry = fresh.preferredProtocol;
      }
    }

    final triedNow = {...tried, protocol.toUpperCase()};
    final nextProtocol = widget.networkSettings.current.tunnel.autoSwitch
        ? nextAutoProtocol(
            configuredProtocols: active.protocolIds,
            tried: triedNow,
            fromAndVpn: active.fromAndVpn,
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
        extras: {...extras, 'connectWaitSeconds': canSwitch ? 18 : 45},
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

      _usage.begin();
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
                : t.connectSwitched
                    .replaceAll('{name}', protocolName(protocol)),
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
    final fill = connected
        ? const [Color(0xFF15803D), Color(0xFF166534)]
        : const [AndVpnTheme.primary, AndVpnTheme.primaryDark];
    final ring = busy
        ? const Color(0x4DF59E0B)
        : connected
            ? const Color(0x3822C55E)
            : const Color(0x2E2563EB);

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: blocked ? 0.55 : 1,
      child: SizedBox.square(
        dimension: 176,
        child: Stack(
          alignment: Alignment.center,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(shape: BoxShape.circle, color: ring),
              child: Padding(
                padding: const EdgeInsets.all(11),
                child: Material(
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: fill,
                      ),
                    ),
                    child: InkWell(
                      onTap: onPressed,
                      child: SizedBox.square(
                        dimension: 142,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                label,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (busy)
              const IgnorePointer(
                child: SizedBox.square(
                  dimension: 159,
                  child: CircularProgressIndicator(
                    strokeWidth: 5,
                    color: Color(0xFFF59E0B),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SelectorBox extends StatelessWidget {
  const _SelectorBox({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(
        color: theme.colorScheme.outline.withValues(alpha: 0.45),
      ),
    );
    return Material(
      color: theme.colorScheme.surface,
      shape: shape,
      child: InkWell(
        onTap: onTap,
        customBorder: shape,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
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
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
