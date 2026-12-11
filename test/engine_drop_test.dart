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

  test('EngineDrop reports the integrated OpenVPN backend without a sidecar', () async {
    final dir = await Directory.systemTemp.createTemp('andvpn_engine_drop_');
    addTearDown(() => dir.delete(recursive: true));

    final drop = EngineDrop(dir.path);
    final report = await drop.probe(protocol: 'OPENVPN');
    expect(report.jniLibsExpected, isFalse);
    expect(report.sidecarPresent, isFalse);
    expect(report.protocol, 'OPENVPN');
    expect(report.note, contains('bundled Android backend'));
  });

  test('EngineDrop paths match ENGINE_DROP layout for xray', () {
    final drop = EngineDrop('/data/files');
    expect(
      drop.sidecarFile('xray', 'libxray.so').path.replaceAll('\\', '/'),
      '/data/files/engines/xray/libxray.so',
    );
  });
}
