import 'package:flutter/foundation.dart';

/// Installed app version — bake at build time; keep in sync with pubspec.
///
/// ```
/// flutter build apk --dart-define=ANDVPN_APP_VERSION=0.4.0
/// ```
class AppVersion {
  const AppVersion._();

  static const String current = String.fromEnvironment(
    'ANDVPN_APP_VERSION',
    defaultValue: '0.4.0',
  );

  /// A small file each release carries, saying which one it is. Downloads are
  /// not held to the API's hourly limit per internet address, which many people
  /// behind one VPN server would use up together.
  static const String updateFileUrl = String.fromEnvironment(
    'ANDVPN_UPDATE_FILE_URL',
    defaultValue: 'https://github.com/enochdongbo/andvpn-mobile/releases/latest/download/update.json',
  );

  /// GitHub Releases latest API, asked when the file above cannot be read.
  static const String releaseApiUrl = String.fromEnvironment(
    'ANDVPN_UPDATE_FEED_URL',
    defaultValue: 'https://api.github.com/repos/enochdongbo/andvpn-mobile/releases/latest',
  );

  /// Where "Update" opens (releases page or Play / download).
  static const String updatePageUrl = String.fromEnvironment(
    'ANDVPN_UPDATE_PAGE_URL',
    defaultValue:
        'https://github.com/enochdongbo/andvpn-mobile/releases/latest',
  );

  /// True in the Google Play build (`--dart-define=ANDVPN_PLAY=true`).
  static const bool fromPlayStore = bool.fromEnvironment('ANDVPN_PLAY');

  /// Apple and Google only allow updates through their own store.
  static bool get updatedByStore =>
      fromPlayStore || defaultTargetPlatform == TargetPlatform.iOS;

  /// Optional Play Store listing (preferred open target when set).
  static const String playStoreUrl = String.fromEnvironment(
    'ANDVPN_PLAY_STORE_URL',
    defaultValue: '',
  );

  /// Public download page (fallback).
  static const String downloadPageUrl = String.fromEnvironment(
    'ANDVPN_DOWNLOAD_PAGE_URL',
    defaultValue: 'https://vpn.andgroupco.com/download',
  );

  static String get openTarget {
    if (playStoreUrl.trim().isNotEmpty) return playStoreUrl.trim();
    return updatePageUrl;
  }
}
