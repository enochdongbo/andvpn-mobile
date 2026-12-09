# AndVPN Mobile

**One Flutter codebase** for **Android + iOS**. Native client only.

> **Native shell + existing web API; no new backend in this repo.**  
> Auth, subscription, and config/session endpoints come from the AndVPN web app (`https://vpn.andgroupco.com`).  
> Xray (V2Ray) and OpenVPN engines run **on-device**, bundled per ABI — same idea as andvpn-desktop.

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
Android AndVpnTunnelService (TUN + packet loop + optional engine)  |  iOS NE scaffold
    ↓
Per-ABI Xray / OpenVPN drop (jniLibs / filesDir — not committed)
```

## Keeping the app small

- Lean deps — Flutter SDK + `intl` + small `qr` for share codes
- Android App Bundle + ABI splits (`armeabi-v7a` / `arm64-v8a`)
- Engine binaries drop under `jniLibs/<abi>/` — see [`docs/ENGINE_DROP.md`](docs/ENGINE_DROP.md)
- Profiles + network prefs as JSON files (no shared_preferences)

## Run / sideload

```powershell
cd andvpn-mobile
$env:PUB_CACHE = "D:\Tools\pub-cache"
D:\Tools\flutter_3.50.1\flutter\bin\flutter pub get
D:\Tools\flutter_3.50.1\flutter\bin\flutter run -d android
# release APK:
D:\Tools\flutter_3.50.1\flutter\bin\flutter build apk --release --dart-define=ANDVPN_APP_VERSION=0.2.0
```

Full distribution notes: [`docs/DISTRIBUTION.md`](docs/DISTRIBUTION.md) · release notes: [`docs/RELEASE_NOTES_0.2.0.md`](docs/RELEASE_NOTES_0.2.0.md)

## Status (0.2.0)

- [x] Brand tokens + mark aligned with desktop
- [x] Connect / Profiles / Settings + en/zh/fr
- [x] Session API + heartbeat + profile disk
- [x] Profiles: ping, sort, rename, share URI/JSON/QR
- [x] Settings subpages (tunnel/DNS/routing/subscription/speed/advanced)
- [x] Update marquee + manual check
- [x] Android TUN + packet loop + gated default route
- [x] iOS Packet Tunnel scaffold (fail-closed) + entitlement docs + Info.plist example
- [x] iOS UI copy (NE-pending on Connect; platform tunnel footnotes)
- [ ] Bundled production Xray / OpenVPN
- [ ] Apple Network Extension entitlement + wired Xcode target + signed IPA / TestFlight
- [ ] Signed APK/AAB on GitHub Releases / site (publish separately)

## Docs

| Doc | Topic |
|---|---|
| [`docs/FEATURE_MAP.md`](docs/FEATURE_MAP.md) | Desktop ↔ mobile parity |
| [`docs/ENGINE_DROP.md`](docs/ENGINE_DROP.md) | Engine binaries + TUN fd |
| [`docs/APPLE_NETWORK_EXTENSION.md`](docs/APPLE_NETWORK_EXTENSION.md) | iOS blockers |
| [`docs/PLATFORM_CHANNELS.md`](docs/PLATFORM_CHANNELS.md) | MethodChannel |
| [`docs/DISTRIBUTION.md`](docs/DISTRIBUTION.md) | Sideload / artifacts |
