# Keeping AndVPN Mobile small

Binary size is a product requirement — treat fat APKs/IPAs as regressions.

## Current dependency budget

| Dependency | Why |
|---|---|
| Flutter SDK | UI + platform channels |
| `flutter_localizations` + `intl` | en / zh / fr |
| `flutter_lints` (dev) | Analyze only |

**Not added (on purpose):** `http`, QR packages, UI kits, Lottie, shared_preferences (profiles are in-memory for now).

Network uses `dart:io` `HttpClient` in `AndVpnApiClient`.

## Packaging rules

- Ship **App Bundle** (Play) / thinned IPA — never a universal APK with every ABI’s Xray/OpenVPN.
- Engines go under `jniLibs/<abi>/` (Android) or thinned slices (iOS) — never fat blobs in `assets/`.
- See `android/app/build.gradle.kts.example` for `abiFilters` + bundle splits.
- Tree-shake Material Icons via `Icons.*` constants only.
- QR share is **deferred** until a light dep is justified.

## Measure later

After the first engine drop, record arm64 AAB download size in CI and reject doubles.
