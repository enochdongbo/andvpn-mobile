import 'package:flutter/services.dart';

/// Platform file / image pickers (no file_picker package).
class FilePick {
  FilePick({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('com.andgroupco.andvpn/files');

  final MethodChannel _channel;

  /// Open system document picker for `.andvpn` / `.conf` / `.ovpn` / JSON.
  /// Returns `{text, name}` or null if cancelled.
  Future<PickedTextFile?> pickConfigFile() async {
    try {
      final raw = await _channel.invokeMethod<dynamic>('pickConfigFile');
      if (raw is! Map) return null;
      final text = raw['text'] as String?;
      if (text == null || text.trim().isEmpty) return null;
      return PickedTextFile(
        text: text,
        name: raw['name'] as String?,
      );
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Pick an image for offline QR decode (`mobile_scanner.analyzeImage`).
  /// Returns a filesystem path the scanner can read, or null.
  Future<String?> pickQrImagePath() async {
    try {
      final path = await _channel.invokeMethod<String>('pickQrImage');
      if (path == null || path.isEmpty) return null;
      return path;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Share/export a `.andvpn` JSON via the system share sheet.
  Future<bool> shareTextFile({
    required String filename,
    required String text,
  }) async {
    try {
      final ok = await _channel.invokeMethod<bool>('shareTextFile', {
        'filename': filename,
        'text': text,
      });
      return ok ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}

class PickedTextFile {
  const PickedTextFile({required this.text, this.name});
  final String text;
  final String? name;
}
