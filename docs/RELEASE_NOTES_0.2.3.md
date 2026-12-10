# AndVPN Mobile 0.2.3 (Android preview)

## Changes

- Download Android updates inside AndVPN, selecting the APK matching the
  device's ABI and showing download progress.
- Validate the APK download and reuse a complete cached APK when Android first
  requires the user to enable installs from AndVPN.
- Hand off to Android's package installer; Android still requires the user to
  confirm installation.
- Preserve the configured Play Store route when one is provided. iOS continues
  to open its configured store/release destination.
- Set the mobile version to 0.2.3 (build 7).

## Distribution limits

- This is an Android prerelease for internal testing. APKs are debug-key signed
  and are not suitable for Google Play.
- Install this release manually once from an existing version; older versions
  do not include the in-app updater. Install over the existing app to preserve
  local profiles and settings. Future stable releases can use the new in-app
  download and installer flow.
- The updater intentionally follows GitHub's stable `/releases/latest` feed,
  which does not return this prerelease.
- No iOS IPA is included. Apple Network Extension approval, provisioning, an
  iOS-compatible packet engine, and a successful signed Mac build are not
  available yet.
- This package does not claim production VPN connectivity on either platform
  without the required native packet engines.
