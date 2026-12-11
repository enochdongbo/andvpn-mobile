# AndVPN Mobile 0.2.8-rc.1 (Android internal prerelease)

## Changes

- Add the WireGuard Android GoBackend and parse imported `.conf` profiles,
  including literal escaped newlines and a default port for host-only endpoints.
- Run tunnel startup off the Android service main thread. WireGuard is reported
  connected only after a peer handshake or received peer traffic.
- Report WireGuard receive/transmit totals from native peer statistics.
- Stop resolving unknown protocols to the Xray engine; unsupported protocols
  now fail clearly instead of launching the wrong backend.
- Set app version to 0.2.8 (build 2012).

## Verification

- Flutter tests: 68 passed.
- Android unit tests: passed.
- Release APKs built for ARMv7 and ARM64.
- ARMv7 APK: 23.7 MiB; ARM64 APK: 27.6 MiB.
- No Android device was attached for a live WireGuard handshake or traffic test.

## Distribution limits

- This prerelease does not establish that WireGuard works against a live server.
  Verify handshake, routing, stop, and reconnect on a physical device before
  promoting it to stable.
- V2Ray/OpenVPN binaries are still not bundled. IPsec, OpenConnect, and SoftEther
  are not implemented in the mobile app.
- APKs use the debug signing key and are for internal testing, not Play Store
  distribution. No signed iOS IPA is included.
