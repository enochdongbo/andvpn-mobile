# AndVPN Mobile

**One Flutter codebase** for **Android + iOS** (Apple devices). Native client only.

> **Native shell + existing web API; no new backend in this repo.**  
> Auth, subscription, and config/session endpoints come from the AndVPN web app (`https://vpn.andgroupco.com`).  
> Xray (V2Ray) and OpenVPN engines run **on-device**, bundled per ABI — same idea as andvpn-desktop for Win/Mac/Linux.

Desktop sibling: [andvpn-desktop](https://github.com/enochdongbo/andvpn-desktop) (Tauri + Vue).

## Why Flutter (not Capacitor / RN / Tauri-mobile)

| Option | Why not (for AndVPN) |
|---|---|
| **Capacitor** | Reuses web UI, but production VPN needs deep `VpnService` / Network Extension plugins; webview shell fights tunnel lifecycle and background constraints. |
| **React Native** | Viable UI, weaker / fragmented path to Packet Tunnel + long-lived tunnel processes vs Flutter’s mature platform-channel + FFI story for native VPN. |
| **Tauri mobile** | Early for production VPN clients; desktop Tauri is great — mobile tunnel entitlements and plugin maturity are not the fit yet. |
| **Flutter** | Real one-codebase Android + iOS, mature path to **VpnService** + **NEPacketTunnel**, lean UI that can still mirror desktop IA. |

## Architecture

```
UI (Home / Configs / Settings)
    ↓
ApiConfig + AndVpnApiClient  →  existing web API (vpn.andgroupco.com)
VpnService + VpnEngine stubs →  MethodChannel
    ↓
Android VpnService  |  iOS Packet Tunnel (Network Extension entitlement later)
    ↓
Bundled Xray / OpenVPN (per-ABI — not fat multi-arch in one blob)
```

API host (override at build time):

```bash
flutter run --dart-define=ANDVPN_API_BASE_URL=https://vpn.andgroupco.com
```

See `.env.example` and `lib/config/api_config.dart`.

## Keeping the app small

Goal: **lean release AAB / IPA** — treat binary size as a product requirement.

- **Lean deps** — Flutter SDK + `intl` only at scaffold; no large UI kits.
- **Android App Bundle + ABI splits** — ship `armeabi-v7a` / `arm64-v8a` (and `x86_64` for emulators in debug only). Do **not** pack every arch’s Xray/OpenVPN into one universal APK by default.
- **Engine binaries** — per-ABI under `jniLibs/<abi>/` (Android) / thinned app slices (iOS). Never commit fat “all arch” engines into `assets/` for production.
- **Tree-shake icons** — use `Icons.*` constants (Flutter tree-shakes Material Icons); avoid whole icon font dumps.
- **Compress / defer assets** — no giant sample `.andvpn` configs in the binary; load profiles from disk / import.
- **Deferred / split** — heavy optional assets load only when needed; prefer store delivery over fat first install.
- **Clean UI** — mirror desktop IA without over-drawing (no decorative kits, no unused lottie packs).

Size budget (initial target, refine with CI): keep the **Play AAB download** for a typical arm64 device **well under a “fat VPN client” feel** — measure after first engine drop; reject regressions that double ABI payloads.

Gradle notes (when engines land): enable `android.bundle.enableUncompressedNativeLibs` carefully; use `ndk.abiFilters` / splits so release never ships unused ABIs.

## Run

Prerequisites: [Flutter stable](https://docs.flutter.dev/get-started/install), Android Studio / Xcode as needed.

```bash
cd andvpn-mobile
flutter pub get
flutter run -d android
# or
flutter run -d ios
```

Flavors / API:

```bash
flutter run --dart-define=ANDVPN_API_BASE_URL=https://vpn.andgroupco.com \
  --dart-define=ANDVPN_CLIENT_TYPE=andvpn-mobile
```

## Size

See [`docs/SIZE.md`](docs/SIZE.md). Pubspec stays lean (Flutter + `intl` only).

## Status (milestone 2)

- [x] Flutter app skeleton + AndVPN branding
- [x] Android + iOS platform trees (`flutter create`)
- [x] Nav: Home / Configs / Settings
- [x] Configs: compact rows, ping placeholder, sort stub, paste import
- [x] Share sheet stub (URI / JSON; QR deferred)
- [x] Settings: Language + Appearance as separate stub pages
- [x] `AndVpnApiClient`: session start/heartbeat/end + v2 manifest hydrate (`dart:io`)
- [x] Feature map: [`docs/FEATURE_MAP.md`](docs/FEATURE_MAP.md)
- [x] VPN stubs: `VpnEngine` / Xray / OpenVPN + MethodChannel TODOs
- [x] i18n: en / zh / fr + OS locale detect
- [ ] Native VpnService / NEPacketTunnel implementations
- [ ] Session heartbeat loop while connected
- [ ] Profile persistence to disk
- [ ] Bundled engine drop + ABI packaging
- [ ] Apple **Network Extension** entitlement (document only — **not claimed done**)

## Apple entitlement (required later)

Shipping a real iOS/macOS VPN tunnel needs an Apple Developer **Network Extension** (Packet Tunnel) capability. This scaffold does **not** claim that entitlement is approved or wired.

## License / product

AndVPN — And Group. Client mirrors desktop feature set over time; see the feature map for sequencing.
