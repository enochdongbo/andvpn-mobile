import 'dart:io';
import 'dart:ui' as ui;

import 'package:andvpn_mobile/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'home_layout_test.dart' show loadShotFonts;

/// Opens every tab at a small phone, phone, sideways and tablet size and fails
/// if anything is cut off. `ANDVPN_SHOTS=/some/folder` also saves pictures.
void main() {
  setUpAll(loadShotFonts);
  final shots = Platform.environment['ANDVPN_SHOTS'];
  for (final (name, size) in [
    ('small', const Size(320, 568)),
    ('phone', const Size(390, 844)),
    ('sideways', const Size(844, 390)),
    ('tablet', const Size(1024, 768)),
  ]) {
    testWidgets('$name: every tab fits', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // The incoming-file stream has no native side in a test.
      tester.binding.defaultBinaryMessenger.setMockStreamHandler(
        const EventChannel('com.andgroupco.andvpn/import_events'),
        MockStreamHandler.inline(onListen: (_, __) {}),
      );
      const key = ValueKey('shot');
      await tester.pumpWidget(
        const RepaintBoundary(key: key, child: AndVpnApp()),
      );
      await tester.pump(const Duration(seconds: 1));
      for (var tab = 0; tab < 4; tab++) {
        await tester.tap(find.byType(NavigationDestination).at(tab));
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull, reason: 'tab $tab');
        if (shots == null) continue;
        final boundary =
            tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
        await tester.runAsync(() async {
          final image = await boundary.toImage();
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          await File('$shots/tab-$name-$tab.png')
              .writeAsBytes(png!.buffer.asUint8List());
        });
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 5));
    });
  }
}
