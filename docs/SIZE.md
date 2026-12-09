# Keeping AndVPN Mobile small

Binary size is a product requirement — treat fat APKs/IPAs as regressions.

## Current dependency budget

| Dependency | Why |
|---|---|
| Flutter SDK | UI + platform channels |
| `flutter_localizations` + `intl` | en / zh / fr |
| `flutter_lints` (dev) | Analyze only |

**Not added (on purpose):** `http`, `path_provider`, QR packages, UI kits, Lottie, shared_preferences.

- Network: `dart:io` `HttpClient` in `AndVpnApiClient`
- Persistence: MethodChannel `getDataDir` + JSON file
- Ping: `dart:io` `Socket` / `HttpClient`

## Packaging rules

- Ship **App Bundle** (Play) / thinned IPA — never a universal APK with every ABI’s Xray/OpenVPN.
- Engines go under `jniLibs/<abi>/` (Android) or NE extension slices (iOS) — never fat blobs in `assets/`.
- See [`ENGINE_DROP.md`](ENGINE_DROP.md) and `android/app/build.gradle.kts` (`abiFilters` + bundle splits).
- Tree-shake Material Icons via `Icons.*` constants only.
- QR share is **deferred** until a light dep is justified.

## Measure later

After the first engine drop, record arm64 AAB download size in CI and reject doubles.

CI already fails if tracked `*.so` / unexpected jniLibs files appear
(`.github/workflows/ci.yml` → `scripts/check_no_engine_binaries.sh`).
