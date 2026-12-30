import 'dart:async';

import 'package:flutter/services.dart';

import '../api/andvpn_api_client.dart';
import '../models/andvpn_models.dart';
import 'profile_import.dart';
import 'profile_store.dart';

/// Listens for Android/iOS open-with / share payloads and imports into [ProfileStore].
class IncomingImportService {
  IncomingImportService({
    required this.api,
    required this.store,
    MethodChannel? channel,
    EventChannel? events,
  })  : _channel =
            channel ?? const MethodChannel('com.andgroupco.andvpn/import'),
        _events =
            events ?? const EventChannel('com.andgroupco.andvpn/import_events');

  final AndVpnApiClient api;
  final ProfileStore store;
  final MethodChannel _channel;
  final EventChannel _events;

  StreamSubscription<dynamic>? _sub;
  bool _busy = false;

  /// Called when a profile was imported (UI can switch to Profiles + snackbar).
  void Function(AndVpnConfig cfg)? onImported;
  void Function(Object error)? onError;

  /// The person's yes. Without it nothing that arrives from outside is saved.
  Future<bool> Function(AndVpnConfig cfg)? confirm;

  void start() {
    _sub?.cancel();
    _sub = _events.receiveBroadcastStream().listen(
      (raw) {
        if (raw is Map) {
          unawaited(_handle(Map<String, dynamic>.from(raw)));
        }
      },
      onError: (_) {},
    );
    unawaited(consumePending());
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
  }

  Future<void> consumePending() async {
    try {
      final raw = await _channel.invokeMethod<dynamic>('consumeIncoming');
      if (raw is Map) {
        await _handle(Map<String, dynamic>.from(raw));
      }
    } on MissingPluginException {
      /* desktop / tests */
    } on PlatformException {
      /* ignore */
    }
  }

  Future<void> _handle(Map<String, dynamic> payload) async {
    if (_busy) return;
    final text = (payload['text'] as String?)?.trim() ?? '';
    if (text.isEmpty) return;
    _busy = true;
    try {
      final cfg = await ProfileImporter(api).importText(text);
      if (!(await confirm?.call(cfg) ?? false)) return;
      onImported?.call(await store.upsert(cfg));
    } catch (e) {
      onError?.call(e);
    } finally {
      _busy = false;
    }
  }
}
