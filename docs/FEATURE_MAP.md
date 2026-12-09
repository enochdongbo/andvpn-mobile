# Desktop → Mobile feature map

Source: **andvpn-desktop**. Mobile is a **native Flutter client** of the same product: existing web API + on-device tunnel engines. No new backend in this repo.

| Desktop (Tauri + Vue) | Mobile (Flutter) | Notes |
|---|---|---|
| Connect / Home | **Connect** tab | Brand mark, session + heartbeat, traffic strip, preference chips |
| Profiles tab (ping, sort, rename, share QR/URI/JSON) | **Profiles** tab | TCP ping, sort (incl. ping), rename, paste import, share URI/JSON/**QR** |
| Servers tab | Via Profiles select + Connect subtitle | No separate Servers tab (mobile IA) |
| Settings hub + subpages | **Settings** hub | Tunnel / DNS / Routing / Subscription / Speed test / Advanced / Language / Appearance / About+updates |
| Language + OS locale detect | `AppLocalizations` + override | en / zh / fr |
| Appearance | Settings → Appearance | Light / dark / system |
| Network prefs (`networkSettings.v1`) | `NetworkSettingsStore` → `network_settings.json` | Same shape; rules CRUD trimmed on mobile |
| Session API `https://vpn.andgroupco.com` | `AndVpnApiClient` | start / heartbeat / end + v2 hydrate |
| Profile disk store | `ProfileDisk` → `profiles.json` | Via MethodChannel `getDataDir` |
| Bundled Xray / OpenVPN | Process when binary dropped; stub otherwise | See [`ENGINE_DROP.md`](ENGINE_DROP.md) |
| Update marquee + Settings check | Top marquee + Settings “Check for updates” | GitHub Releases feed; opens release/Play URL |
| Connect traffic strip | Home strip | Live when Android packet loop reports `available` |
| Brand tokens (blue `#2563eb`) | `AndVpnTheme` + `assets/branding/` | Aligned with desktop |

## API (existing web — do not rebuild)

- Default base: `https://vpn.andgroupco.com` (`--dart-define=ANDVPN_API_BASE_URL=…`)
- Privacy: `https://vpn.andgroupco.com/privacy`
- Session: `POST /api/vpn/session/start|heartbeat|end`
- Manifest hydrate: GET `fetchUrl` + `token` (+ `protocols`, `clientType=mobile`)

## Platform entitlements (honest)

- **Android:** VPN permission + TUN + **packet loop** + optional engine (`ANDVPN_TUN_FD`). Default route **only** when Settings → Tunnel → Enforce default route **and** engine mode. Without a real engine that processes the TUN, enforceRoutes can black-hole traffic.
- **iOS / Apple:** Flutter UI parity with Android 0.2.0; Packet Tunnel **scaffold** (settings applied then fail-closed). Entitlement + Xcode NE target + engine + IPA still required — see [`APPLE_NETWORK_EXTENSION.md`](APPLE_NETWORK_EXTENSION.md).

## Remaining gaps vs desktop

- Full routing-rule CRUD / geo asset import UI
- Separate Servers tab / protocol picker accents
- Camera QR import (share QR export exists)
- Privileged helper / install-permission sheets (desktop-only)
- Production engines bundled in CI (still drop-in)
- iOS NE production path (Apple account blockers)

## Size

See [`SIZE.md`](SIZE.md).
