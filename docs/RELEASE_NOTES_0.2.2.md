# AndVPN Mobile 0.2.2 (Android preview)

## Changes

- Add an embedded iOS Packet Tunnel target and wire `NETunnelProviderManager`
  setup, start, stop, and status through the native bridge.
- Provide separate ARMv7 (20.4 MiB) and ARM64 (24.2 MiB) Android APKs instead
  of the 66.5 MiB universal APK.
- Keep the iOS provider fail-closed before it changes network routes; a
  compatible packet engine and Apple's entitlement approval are still required.
- Set the mobile version to 0.2.2 (build 6).

## Distribution limits

- This prerelease contains ARMv7 and ARM64 Android APKs for internal testing.
  Both are debug-key signed and are not suitable for Google Play.
- No iOS IPA is included. Apple Network Extension approval, provisioning, an
  iOS-compatible packet engine, and a successful signed Mac build are not
  available yet.
- This package does not claim production VPN connectivity on either platform
  without the required native packet engines.
