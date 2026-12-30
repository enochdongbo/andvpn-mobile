import 'package:andvpn_mobile/features/configs/qr_scan_page.dart';
import 'package:andvpn_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  testWidgets('camera permission error offers app settings', (tester) async {
    var settingsOpened = false;
    await tester.pumpWidget(_app(
      controllerFactory: _PermissionDeniedController.new,
      requestCameraPermission: () async => PermissionStatus.permanentlyDenied,
      openSettings: () async {
        settingsOpened = true;
        return true;
      },
    ));
    await tester.pumpAndSettle();

    expect(find.text('Open app settings'), findsOneWidget);
    await tester.tap(find.text('Open app settings'));
    await tester.pumpAndSettle();
    expect(settingsOpened, isTrue);
  });

  testWidgets('allow camera requests permission and restarts scanning',
      (tester) async {
    final controllers = <MobileScannerController>[];
    var permissionRequested = false;
    await tester.pumpWidget(_app(
      controllerFactory: () {
        final controller = controllers.isEmpty
            ? _PermissionDeniedController()
            : _RunningScannerController();
        controllers.add(controller);
        return controller;
      },
      requestCameraPermission: () async {
        permissionRequested = true;
        return PermissionStatus.granted;
      },
      openSettings: () async => true,
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Allow camera access'));
    await tester.pumpAndSettle();

    expect(permissionRequested, isTrue);
    expect(controllers, hasLength(2));
    expect((controllers.last as _RunningScannerController).startCalls, 1);
    expect(find.text('Allow camera access'), findsNothing);
  });

  testWidgets('permanently denied camera permission opens app settings',
      (tester) async {
    var settingsOpened = false;
    await tester.pumpWidget(_app(
      controllerFactory: _PermissionDeniedController.new,
      requestCameraPermission: () async => PermissionStatus.permanentlyDenied,
      openSettings: () async {
        settingsOpened = true;
        return true;
      },
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Allow camera access'));
    await tester.pumpAndSettle();
    expect(settingsOpened, isTrue);
  });

  testWidgets('retry replaces a permission-denied scanner controller',
      (tester) async {
    final controllers = <_PermissionDeniedController>[];
    await tester.pumpWidget(_app(
      controllerFactory: () {
        final controller = _PermissionDeniedController();
        controllers.add(controller);
        return controller;
      },
      requestCameraPermission: () async => PermissionStatus.denied,
      openSettings: () async => true,
    ));
    await tester.pumpAndSettle();
    expect(controllers, hasLength(1));

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(controllers.first.stopCalls, 0);

    await tester.tap(find.text('Retry camera'));
    await tester.pumpAndSettle();

    expect(controllers, hasLength(2));
    expect(controllers.last.startCalls, 1);
  });
}

Widget _app({
  required QrScannerControllerFactory controllerFactory,
  required CameraPermissionRequest requestCameraPermission,
  required Future<bool> Function() openSettings,
}) {
  return MaterialApp(
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: QrScanPage(
      controllerFactory: controllerFactory,
      requestCameraPermission: requestCameraPermission,
      openSettings: openSettings,
    ),
  );
}

class _PermissionDeniedController extends MobileScannerController {
  _PermissionDeniedController() : super(autoStart: false);

  int startCalls = 0;
  int stopCalls = 0;

  @override
  Future<void> start({
    CameraFacing? cameraDirection,
    CameraLensType? cameraLensType,
  }) async {
    startCalls++;
    value = value.copyWith(
      isInitialized: true,
      isRunning: false,
      error: const MobileScannerException(
        errorCode: MobileScannerErrorCode.permissionDenied,
      ),
    );
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }

  @override
  Future<void> updateScanWindow(Rect? window) async {}
}

class _RunningScannerController extends MobileScannerController {
  _RunningScannerController() : super(autoStart: false);

  int startCalls = 0;

  @override
  Future<void> start({
    CameraFacing? cameraDirection,
    CameraLensType? cameraLensType,
  }) async {
    startCalls++;
    value = value.copyWith(
      isInitialized: true,
      isRunning: true,
    );
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> updateScanWindow(Rect? window) async {}
}
