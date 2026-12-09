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
SessionHeartbeat             →  /api/vpn/session/heartbeat while connected
ProfileDisk                  →  profiles.json (app files dir)
VpnService + VpnPlatform     →  MethodChannel com.andgroupco.andvpn/vpn
    ↓
Android AndVpnTunnelService (TUN up; engine stub)  |  iOS Packet Tunnel stub (NE later)
    ↓
Bundled Xray / OpenVPN (per-ABI drop path — not in tree yet)
```

API host (override at build time):

```bash
flutter run --dart-define=ANDVPN_API_BASE_URL=https://vpn.andgroupco.com
```

See `.env.example` and `lib/config/api_config.dart`.

## Keeping the app small

Goal: **lean release AAB / IPA** — treat binary size as a product requirement.

- **Lean deps** — Flutter SDK + `intl` only; no `http` / `path_provider` / QR kits.
- **Android App Bundle + ABI splits** — ship `armeabi-v7a` / `arm64-v8a`.
- **Engine binaries** — drop under `jniLibs/<abi>/` later; see [`docs/ENGINE_DROP.md`](docs/ENGINE_DROP.md).
- **Tree-shake icons** — `Icons.*` constants only.
- **Profiles on disk** — single JSON file; no shared_preferences.

## Run

```bash
cd andvpn-mobile
set PUB_CACHE=D:\Tools\pub-cache
D:\Tools\flutter_3.50.1\flutter\bin\flutter pub get
D:\Tools\flutter_3.50.1\flutter\bin\flutter run -d android
```

## Status (milestone 4 — Android TUN path)

- [x] Flutter app skeleton + AndVPN branding
- [x] Android + iOS platform trees
- [x] Nav: Home / Configs / Settings + i18n
- [x] `AndVpnApiClient`: session start/heartbeat/end + v2 hydrate
- [x] Android **VpnService.prepare** + **Builder.establish()** TUN (engine still stub; no default route)
- [x] Home **connect/disconnect** → MethodChannel end-to-end
- [x] iOS Packet Tunnel / NE **stub + expanded entitlement docs** (not App Store ready)
- [x] Session **heartbeat loop** while connected
- [x] Profile **persistence** to disk (`profiles.json`)
- [x] Real **TCP ping** via `dart:io` (HTTP helper available)
- [x] Engine **drop path** docs + lean `EngineDrop` sidecar probe (no fat binaries)
- [ ] Engine process + packet loop + intentional routes
- [ ] Bundled per-ABI Xray / OpenVPN
- [ ] Apple **Network Extension** entitlement approved + wired

## Apple entitlement (required later)

Shipping a real iOS VPN tunnel needs an Apple Developer **Network Extension** (Packet Tunnel) capability. This repo documents the path and ships stubs — it does **not** claim that entitlement is approved or wired.

## License / product

AndVPN — And Group. Client mirrors desktop feature set over time; see the feature map for sequencing.
