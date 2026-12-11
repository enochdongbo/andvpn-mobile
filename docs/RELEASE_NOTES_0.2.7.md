# AndVPN Mobile 0.2.7 (Android internal release)

## Changes

- Request QR camera permission from the scanner after denial, with an app
  settings fallback when access is permanently denied. Retry with a fresh
  scanner controller and avoid stopping on `inactive`.
- Fix mobile layout overflow in the profile import sheet and protocol picker;
  long protocol lists now scroll within the safe area.
- Fail before TUN setup when the Android protocol engine is missing instead of
  presenting a packet-counting stub as a connected VPN.
- Do not run a second reader against an engine-owned TUN. Traffic counters
  remain unavailable until the engine reports them.
- Set app version to 0.2.7 (build 2011).

## Distribution limits

- The Xray and OpenVPN engine implementations are not bundled in this Flutter
  app. V2Ray/OpenVPN traffic will not route until those backends are integrated.
- Android APKs use the debug signing key and are for internal sideload testing,
  not Google Play distribution.
- No signed iOS IPA is included. Apple Network Extension entitlement and an
  engine inside the extension remain required.
