# Desktop → Mobile feature map

Source: **andvpn-desktop**. Mobile is a **native Flutter client** of the same product: existing web API + on-device tunnel engines. No new backend in this repo.

| Desktop (Tauri + Vue) | Mobile (Flutter) | Notes |
|---|---|---|
| Connect / Home | **Connect** tab | Brand mark, session + heartbeat, traffic strip, preference chips |
| Profiles tab (ping, sort, rename, share QR/URI/JSON) | **Profiles** tab | TCP ping, sort, rename; **Add profile** sheet (file / camera QR / QR image / paste+clipboard); share URI/JSON/QR/**export file** |
| Connect QR + Add buttons | Connect row actions | Scan QR + Add profile (desktop parity) |
| Open `.andvpn` from Files | Android intent-filters + iOS UTI | See [`FILE_ASSOCIATION.md`](FILE_ASSOCIATION.md) |
| Servers tab | **Servers** tab + Connect server chip | Active-profile servers are selectable; public catalog is informational; desktop-style primary-host fallback |
| Protocol picker | Connect protocol chip | Protocol accents + configured/planned |
| Settings hub + subpages | **Settings** hub (Network / App / About) | Tunnel / DNS / Routing / Subscription / Speed test / Advanced / Language / Appearance / About+updates |
| Language + OS locale detect | `AppLocalizations` + override | en / zh / fr |
| Appearance | Settings → Appearance | Light / dark / system |
| Network prefs (`networkSettings.v1`) | `NetworkSettingsStore` → `network_settings.json` | Same shape; **routing rules CRUD lite** (domains/IPs); geo import still desktop |
| Session API `https://vpn.andgroupco.com` | `AndVpnApiClient` | start / heartbeat / end + v2 hydrate |
| Profile disk store | `ProfileDisk` → `profiles.json` | Via MethodChannel `getDataDir` |
| Bundled Xray | Process when binary dropped; stub otherwise | See [`ENGINE_DROP.md`](ENGINE_DROP.md) |
| OpenVPN | Android OpenVPN 2 backend from pinned ICS OpenVPN source; real server handshake not yet verified | See [`ENGINE_DROP.md`](ENGINE_DROP.md) |
| Update marquee + Settings check | Top marquee + Settings “Check for updates” | Android downloads the matching APK in-app and hands off to Android's installer; iOS opens its configured store/release destination |
| Connect traffic strip | Home strip | Session totals/rates when reported; daily and packet counters display only when native provides them |
| Brand tokens (blue `#2563eb`) | `AndVpnTheme` + `assets/branding/` | Aligned with desktop |

## API (existing web — do not rebuild)

- Default base: `https://vpn.andgroupco.com` (`--dart-define=ANDVPN_API_BASE_URL=…`)
- Privacy: `https://vpn.andgroupco.com/privacy`
- Session: `POST /api/vpn/session/start|heartbeat|end`
- Manifest hydrate: GET `fetchUrl` + `token` (+ `protocols`, `clientType=mobile`)

## Platform entitlements (honest)

- **Android:** VPN permission + engine-backed TUN (`ANDVPN_TUN_FD`). Missing engine fails closed before TUN setup. Default route **only** when Settings → Tunnel → Enforce default route **and** engine mode. Traffic totals await engine-owned counters; a second TUN reader would steal packets.
- **iOS / Apple:** Flutter UI parity with Android 0.2.7; embedded Packet Tunnel target and manager lifecycle are wired. Provider fails before applying routes; Apple entitlement/profiles, a packet engine, and a signed IPA remain — see [`APPLE_NETWORK_EXTENSION.md`](APPLE_NETWORK_EXTENSION.md) · [`IOS_XCODE_SETUP.md`](IOS_XCODE_SETUP.md).

## Remaining gaps vs desktop

See [`DESKTOP_PARITY.md`](DESKTOP_PARITY.md) for the full screen checklist.

- Geo asset file/HTTPS import and upstream downloads stage `geoip.dat` and
  `geosite.dat` in app-private storage; mobile tunnel engines do not consume
  the staged files yet.
- Privileged helper / install-permission sheets (desktop-only)
- Production engines bundled in CI (still drop-in)
- iOS NE production path (Apple account blockers)
- iOS in-app install/restart (Android downloads updates in-app but requires Android's installer confirmation)
- Native daily/packet traffic counters (UI consumes them when available)
- Connected-but-unusable tunnel health detection is not exposed by the mobile native bridge

## Size

See [`SIZE.md`](SIZE.md).
