import 'package:flutter/material.dart';

import '../../api/andvpn_api_client.dart';
import '../../l10n/app_localizations.dart';
import '../../services/profile_store.dart';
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

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);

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
                const Spacer(),
                Center(
                  child: Container(
                    width: 168,
                    height: 168,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: theme.colorScheme.primary.withValues(alpha: 0.10),
                      border: Border.all(
                        color:
                            theme.colorScheme.primary.withValues(alpha: 0.35),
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
                          _sessionToken == null
                              ? t.homeConnect
                              : t.homeDisconnect,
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
      try {
        await widget.api.endSession(
          sessionToken: _sessionToken!,
          deviceId: active.deviceId,
        );
      } catch (_) {/* best-effort */}
      try {
        await widget.vpn.disconnect(
          protocol: active.activeProtocol.isEmpty
              ? 'V2RAY'
              : active.activeProtocol,
        );
      } catch (_) {/* stub */}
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
    await widget.vpn.requestVpnPermission();

    try {
      final session = await widget.api.startSession(
        deviceId: active.deviceId,
        protocol: active.activeProtocol.isEmpty
            ? 'V2RAY'
            : active.activeProtocol,
        deviceToken: active.connection.fetchToken,
      );
      if (!mounted) return;
      setState(() => _sessionToken = session.sessionToken);
      if (!mounted) return;
      ScaffoldMessenger.of(this.context).showSnackBar(
        SnackBar(content: Text(t.homeSessionOk)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(this.context).showSnackBar(
        SnackBar(content: Text('${t.homeSessionFail}: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
