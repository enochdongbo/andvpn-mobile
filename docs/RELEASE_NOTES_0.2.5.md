# AndVPN Mobile 0.2.5 (Android internal release)

## Changes

- Fix Connect-tab QR and add-profile actions so they navigate from a context
  attached to the app's Navigator.
- Start the QR camera after the scanner view is mounted and manage camera
  start/stop across app lifecycle changes.
- Update Android camera and barcode-scanning dependencies while retaining the
  existing iOS 15.0 deployment target.
- Wait for Android VPN service readiness on a worker and deliver the
  method-channel result back on the main thread.
- Set the mobile version to 0.2.5 (build 9).

## Distribution limits

- Android APKs use the debug signing key and are for internal sideload testing,
  not Google Play distribution.
- The Android tunnel still requires the optional engine binary for protocol
  traffic; the TUN stub is not a production VPN.
- No signed iOS IPA is included. The iOS deployment target remains 15.0.
