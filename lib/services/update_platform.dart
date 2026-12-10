import 'package:flutter/services.dart';

enum ApkInstallHandoff { permissionRequired, installerOpened }

abstract interface class UpdatePlatform {
  Future<List<String>> getSupportedAbis();

  Future<String> getUpdateCacheDirectory();

  Future<ApkInstallHandoff> installApk(String path);
}

class MethodChannelUpdatePlatform implements UpdatePlatform {
  MethodChannelUpdatePlatform({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('com.andvpn/update');

  final MethodChannel _channel;

  @override
  Future<List<String>> getSupportedAbis() async {
    final abis = await _channel.invokeListMethod<String>('getSupportedAbis');
    if (abis == null || abis.isEmpty) {
      throw StateError('Android did not report supported APK architectures.');
    }
    return abis;
  }

  @override
  Future<String> getUpdateCacheDirectory() async {
    final path = await _channel.invokeMethod<String>('getUpdateCacheDirectory');
    if (path == null || path.isEmpty) {
      throw StateError('Android did not provide an update cache directory.');
    }
    return path;
  }

  @override
  Future<ApkInstallHandoff> installApk(String path) async {
    final result = await _channel.invokeMapMethod<String, dynamic>(
      'installApk',
      {'path': path},
    );
    return switch (result?['state']) {
      'permission_required' => ApkInstallHandoff.permissionRequired,
      'installer_opened' => ApkInstallHandoff.installerOpened,
      _ => throw StateError('Android returned an unknown APK install state.'),
    };
  }
}
