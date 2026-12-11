# AndVPN Mobile

**One Flutter codebase** for **Android + iOS**. Native client only.

> **Native shell + existing web API; no new backend in this repo.**  
> Auth, subscription, and config/session endpoints come from the AndVPN web app (`https://vpn.andgroupco.com`).  
> VPN engines run **on-device**. Android now bundles WireGuard; Xray (V2Ray) and OpenVPN still need their per-ABI engine packages.

Desktop sibling: [andvpn-desktop](https://github.com/enochdongbo/andvpn-desktop) (Tauri + Vue).

## Architecture

```
UI (Connect / Profiles / Settings)
    ↓
ApiConfig + AndVpnApiClient  →  existing web API (vpn.andgroupco.com)
SessionHeartbeat             →  /api/vpn/session/heartbeat while connected
ProfileDisk + NetworkSettingsStore → profiles.json / network_settings.json
VpnService + VpnPlatform     →  MethodChannel com.andgroupco.andvpn/vpn
    ↓
Android AndVpnTunnelService (WireGuard backend + optional Xray/OpenVPN engine)  |  iOS NE scaffold
    ↓
Per-ABI Xray / OpenVPN drop (jniLibs / filesDir — not committed)
```

## Keeping the app small

- Per-ABI Android builds; WireGuard's native backend is included in each APK
- Android APKs split per ABI (`armeabi-v7a` / `arm64-v8a`)
- Engine binaries drop under `jniLibs/<abi>/` — see [`docs/ENGINE_DROP.md`](docs/ENGINE_DROP.md)
- Profiles + network prefs as JSON files (no shared_preferences)
- QR import via camera scan, image picker, paste, and clipboard

## Run / sideload

```powershell
cd andvpn-mobile
$env:PUB_CACHE = "D:\Tools\pub-cache"
D:\Tools\flutter_3.50.1\flutter\bin\flutter pub get
D:\Tools\flutter_3.50.1\flutter\bin\flutter run -d android
# release APK:
D:\Tools\flutter_3.50.1\flutter\bin\flutter build apk --release --split-per-abi --target-platform android-arm,android-arm64 --dart-define=ANDVPN_APP_VERSION=0.2.8
```

Full distribution notes: [`docs/DISTRIBUTION.md`](docs/DISTRIBUTION.md) · release notes: [`docs/RELEASE_NOTES_0.2.8-rc.1.md`](docs/RELEASE_NOTES_0.2.8-rc.1.md)

## Status (0.2.8)

- [x] Brand tokens + mark aligned with desktop
- [x] Connect / Profiles / Settings + en/zh/fr
- [x] Session API + heartbeat + profile disk
- [x] Profiles: ping, sort, rename, share URI/JSON/QR, paste/clipboard URI import
- [x] Settings subpages + **routing rules CRUD lite**
- [x] Geo assets: validated file/HTTPS import and V2Fly downloads staged in private storage; engine use remains pending
- [x] Android in-app APK download + system installer handoff; manual sideload needed once to install this updater
- [x] Android WireGuard GoBackend integration; handshake required before connected, native byte counters
- [x] Android fails closed when a protocol backend is absent
- [ ] Physical-device WireGuard handshake and traffic verification
- [ ] Production Xray / OpenVPN engines and engine-owned traffic counters
- [ ] Android IPsec, OpenConnect, and SoftEther backends
- [x] iOS Packet Tunnel target + manager lifecycle (provider remains fail-closed)
- [x] Store listing readiness (display name, icons paths, permission copy)
- [ ] Apple entitlement approval + provisioning + compatible packet engine + signed IPA / TestFlight
- [ ] Play Console publish

## Docs

| Doc | Topic |
|---|---|
| [`docs/FEATURE_MAP.md`](docs/FEATURE_MAP.md) | Desktop ↔ mobile parity |
| [`docs/ENGINE_DROP.md`](docs/ENGINE_DROP.md) | Engine binaries + TUN fd |
| [`docs/APPLE_NETWORK_EXTENSION.md`](docs/APPLE_NETWORK_EXTENSION.md) | iOS blockers |
| [`docs/IOS_XCODE_SETUP.md`](docs/IOS_XCODE_SETUP.md) | Exact Mac + Xcode steps |
| [`docs/CI_IOS.md`](docs/CI_IOS.md) | iOS CI limits |
| [`docs/STORE_LISTING.md`](docs/STORE_LISTING.md) | Icons / names / permissions |
| [`docs/FILE_ASSOCIATION.md`](docs/FILE_ASSOCIATION.md) | Open `.andvpn` with AndVPN |
| [`docs/PLATFORM_CHANNELS.md`](docs/PLATFORM_CHANNELS.md) | MethodChannel |
| [`docs/DISTRIBUTION.md`](docs/DISTRIBUTION.md) | Sideload / artifacts |
