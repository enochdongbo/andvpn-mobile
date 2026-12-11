import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../l10n/app_localizations.dart';

typedef QrScannerControllerFactory = MobileScannerController Function();
typedef CameraPermissionRequest = Future<PermissionStatus> Function();

MobileScannerController _createScannerController() => MobileScannerController(
      autoStart: false,
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
      formats: const [BarcodeFormat.qrCode],
    );

Future<PermissionStatus> _requestCameraPermission() =>
    Permission.camera.request();

/// Full-screen camera QR scan — desktop webcam parity.
class QrScanPage extends StatefulWidget {
  const QrScanPage({
    super.key,
    this.controllerFactory = _createScannerController,
    this.openSettings = openAppSettings,
    this.requestCameraPermission = _requestCameraPermission,
  });

  final QrScannerControllerFactory controllerFactory;
  final Future<bool> Function() openSettings;
  final CameraPermissionRequest requestCameraPermission;

  @override
  State<QrScanPage> createState() => _QrScanPageState();
}

class _QrScanPageState extends State<QrScanPage> with WidgetsBindingObserver {
  late MobileScannerController _controller;
  bool _handled = false;
  bool _permissionRequestInFlight = false;
  Future<void>? _startInFlight;

  @override
  void initState() {
    super.initState();
    _controller = widget.controllerFactory();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_startScanner());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        if (_controller.value.error?.errorCode ==
            MobileScannerErrorCode.permissionDenied) {
          unawaited(_retryScanner());
        } else {
          unawaited(_startScanner());
        }
        break;
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        unawaited(_stopScanner());
        break;
      case AppLifecycleState.inactive:
        break;
    }
  }

  bool get _shouldPauseScanner {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused;
  }

  Future<void> _startScanner() async {
    if (!mounted) return;
    final inFlight = _startInFlight;
    if (inFlight != null) {
      await inFlight;
      return;
    }

    final start = _startAndReconcileLifecycle();
    _startInFlight = start;
    try {
      await start;
    } finally {
      _startInFlight = null;
    }
  }

  Future<void> _startAndReconcileLifecycle() async {
    await _controller.start();
    if (!mounted || _shouldPauseScanner) {
      await _controller.stop();
    }
  }

  Future<void> _stopScanner() async {
    await _startInFlight;
    if (!_shouldPauseScanner) return;
    await _controller.stop();
  }

  Future<void> _retryScanner() async {
    await _startInFlight;
    if (!mounted) return;
    final previous = _controller;
    if (previous.value.isRunning) await previous.stop();
    if (!mounted) return;
    setState(() {
      _controller = widget.controllerFactory();
    });
    await WidgetsBinding.instance.endOfFrame;
    await previous.dispose();
    if (!mounted) return;
    await _startScanner();
  }

  Future<void> _openSettings() async {
    final t = AppLocalizations.of(context);
    try {
      if (await widget.openSettings()) return;
    } on PlatformException catch (error) {
      if (!mounted) return;
      _showSettingsFailure(error.message ?? t.qrSettingsUnavailable);
      return;
    }

    if (mounted) _showSettingsFailure(t.qrSettingsUnavailable);
  }

  Future<void> _requestCameraAccess() async {
    if (_permissionRequestInFlight) return;
    setState(() => _permissionRequestInFlight = true);
    final t = AppLocalizations.of(context);
    try {
      final status = await widget.requestCameraPermission();
      if (!mounted) return;
      if (status.isGranted) {
        await _retryScanner();
      } else if (status.isPermanentlyDenied || status.isRestricted) {
        await _openSettings();
      } else {
        _showSettingsFailure(t.qrPermissionStillDenied);
      }
    } on PlatformException catch (error) {
      if (mounted) {
        _showSettingsFailure(error.message ?? t.qrPermissionRequestFailed);
      }
    } finally {
      if (mounted) setState(() => _permissionRequestInFlight = false);
    }
  }

  void _showSettingsFailure(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_disposeScanner());
    super.dispose();
  }

  Future<void> _disposeScanner() async {
    await _startInFlight;
    await _controller.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw == null || raw.isEmpty) continue;
      _handled = true;
      Navigator.of(context).pop(raw);
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(t.importScanTitle),
        actions: [
          IconButton(
            tooltip: t.qrClose,
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            key: ObjectKey(_controller),
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error, child) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.no_photography_outlined,
                      color: Colors.white,
                      size: 40,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      t.qrCameraUnavailable,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      error.errorDetails?.message ?? error.errorCode.name,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _retryScanner,
                      icon: const Icon(Icons.refresh),
                      label: Text(t.qrRetry),
                    ),
                    if (error.errorCode ==
                        MobileScannerErrorCode.permissionDenied) ...[
                      FilledButton.icon(
                        onPressed: _permissionRequestInFlight
                            ? null
                            : _requestCameraAccess,
                        icon: _permissionRequestInFlight
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.photo_camera_outlined),
                        label: Text(t.qrAllowCamera),
                      ),
                      TextButton.icon(
                        onPressed:
                            _permissionRequestInFlight ? null : _openSettings,
                        icon: const Icon(Icons.settings_outlined),
                        label: Text(t.qrOpenSettings),
                      ),
                    ],
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(t.qrChooseImage),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              color: Colors.black54,
              child: Text(
                t.qrHint,
                textAlign: TextAlign.center,
                style:
                    theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
