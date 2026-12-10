# AndVPN Mobile 0.2.4 (Android internal release)

## Changes

- Import `geoip.dat` and `geosite.dat` from the native file picker or an HTTPS
  URL; V2Fly `dlc.dat` imports are stored as `geosite.dat`.
- Download the latest GeoIP and domain-list assets from their V2Fly GitHub
  releases, with progress and per-file status in Routing settings.
- Store validated files under app-private `geo-assets/` without replacing
  bundled app assets; incomplete downloads do not replace existing files.
- Set the mobile version to 0.2.4 (build 8).

## Distribution limits

- Staged Geo files are not yet consumed by Android or iOS tunnel engines.
- This is a stable GitHub release for internal sideload testing. Android APKs
  are debug-key signed and are not suitable for Google Play.
- No iOS IPA is included. Apple Network Extension approval, provisioning, an
  iOS-compatible packet engine, and a successful signed Mac build are not
  available yet.
- This package does not claim production VPN connectivity on either platform
  without the required native packet engines.
