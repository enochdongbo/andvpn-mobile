import 'dart:io';

/// Lean probe for optional engine sidecars under app files dir.
///
/// Does **not** download binaries. jniLibs packaged engines are separate;
/// this only checks `filesDir/engines/<name>/` for a future single-ABI drop
/// (see docs/ENGINE_DROP.md).
class EngineDrop {
  EngineDrop(this.dataDir);

  /// App-private files directory (`getDataDir` / filesDir).
  final String dataDir;

  String sidecarDir(String name) => '$dataDir${Platform.pathSeparator}engines'
      '${Platform.pathSeparator}$name';

  File sidecarFile(String name, String binary) =>
      File('${sidecarDir(name)}${Platform.pathSeparator}$binary');

  Future<bool> hasSidecar(String name, String binary) =>
      sidecarFile(name, binary).exists();

  /// Probe expected names for [protocol] without shipping fat assets.
  Future<EngineDropReport> probe({required String protocol}) async {
    final p = protocol.toUpperCase();
    if (p == 'OPENVPN') {
      final openvpn = await hasSidecar('openvpn', 'libopenvpn.so');
      return EngineDropReport(
        protocol: 'OPENVPN',
        jniLibsExpected: true,
        sidecarPresent: openvpn,
        sidecarPath: sidecarDir('openvpn'),
        note: openvpn
            ? 'Optional OpenVPN sidecar found under filesDir'
            : 'No OpenVPN sidecar; drop via jniLibs or filesDir/engines/openvpn/',
      );
    }
    final xray = await hasSidecar('xray', 'libxray.so');
    return EngineDropReport(
      protocol: 'V2RAY',
      jniLibsExpected: true,
      sidecarPresent: xray,
      sidecarPath: sidecarDir('xray'),
      note: xray
          ? 'Optional Xray sidecar found under filesDir'
          : 'No Xray sidecar; drop via jniLibs or filesDir/engines/xray/',
    );
  }
}

class EngineDropReport {
  const EngineDropReport({
    required this.protocol,
    required this.jniLibsExpected,
    required this.sidecarPresent,
    required this.sidecarPath,
    required this.note,
  });

  final String protocol;
  final bool jniLibsExpected;
  final bool sidecarPresent;
  final String sidecarPath;
  final String note;
}
