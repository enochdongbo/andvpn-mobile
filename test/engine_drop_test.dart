import 'dart:io';

import 'package:andvpn_mobile/vpn/engine_drop.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('EngineDrop reports missing sidecar without downloading', () async {
    final dir = await Directory.systemTemp.createTemp('andvpn_engine_drop_');
    addTearDown(() => dir.delete(recursive: true));

    final drop = EngineDrop(dir.path);
    final report = await drop.probe(protocol: 'V2RAY');

    expect(report.protocol, 'V2RAY');
    expect(report.jniLibsExpected, isTrue);
    expect(report.sidecarPresent, isFalse);
    expect(report.sidecarPath, contains('engines'));
    expect(report.sidecarPath, contains('xray'));
  });

  test('EngineDrop detects present openvpn sidecar file', () async {
    final dir = await Directory.systemTemp.createTemp('andvpn_engine_drop_');
    addTearDown(() => dir.delete(recursive: true));

    final drop = EngineDrop(dir.path);
    final file = drop.sidecarFile('openvpn', 'libopenvpn.so');
    await file.parent.create(recursive: true);
    await file.writeAsString('stub');

    final report = await drop.probe(protocol: 'OPENVPN');
    expect(report.sidecarPresent, isTrue);
    expect(report.protocol, 'OPENVPN');
  });

  test('EngineDrop paths match ENGINE_DROP layout for xray', () {
    final drop = EngineDrop('/data/files');
    expect(
      drop.sidecarFile('xray', 'libxray.so').path.replaceAll('\\', '/'),
      '/data/files/engines/xray/libxray.so',
    );
  });
}
