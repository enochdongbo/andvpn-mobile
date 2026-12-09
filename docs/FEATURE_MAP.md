# Desktop → Mobile feature map

Source: **andvpn-desktop**. Mobile is a **native Flutter client** of the same product: existing web API + on-device tunnel engines. No new backend in this repo.

| Desktop (Tauri + Vue) | Mobile (Flutter) | Notes |
|---|---|---|
| Connect / Home | **Home** tab | Connect CTA → MethodChannel; session + heartbeat; Android TUN |
| Profiles tab (compact, ping ms, Ping all, sort, rename, share QR/URI/JSON) | **Configs** tab | Compact rows, **TCP ping**, sort, paste import, share sheet (URI/JSON; QR deferred) |
| Settings hub | **Settings** hub | Language + Appearance as separate pages |
| Language + OS locale detect | `AppLocalizations` + override stub | en / zh / fr |
| Appearance | Settings → Appearance | Light / dark / system stubs |
| Session API `https://vpn.andgroupco.com` | `AndVpnApiClient` | start / heartbeat / end + v2 hydrate |
| Heartbeat while connected | `SessionHeartbeat` | Timer → `/api/vpn/session/heartbeat` |
| Profile disk store | `ProfileDisk` → `profiles.json` | Via MethodChannel `getDataDir` (no path_provider) |
| Bundled Xray / OpenVPN | Process when binary dropped; stub otherwise | See [`ENGINE_DROP.md`](ENGINE_DROP.md) |
| Install-permission interim sheet | **N/A** on mobile | Platform VPN consent dialogs |
| Update marquee + Settings check | Top marquee + Settings “Check for updates” | GitHub Releases feed; opens release/Play URL (no in-app APK fetch) |
| Connect traffic strip | Home strip | Stub zeros until `getTrafficStats.available` |

## API (existing web — do not rebuild)

- Default base: `https://vpn.andgroupco.com` (`--dart-define=ANDVPN_API_BASE_URL=…`)
- Privacy: `https://vpn.andgroupco.com/privacy`
- Session: `POST /api/vpn/session/start|heartbeat|end`
- Manifest hydrate: GET `fetchUrl` + `token` (+ `protocols`, `clientType=mobile`)

## Platform entitlements (honest)

- **Android:** **Real** VPN permission + TUN; engine **process** when binary dropped (`protect` + ready); **no** default route / packet loop — not production VPN
- **iOS / Apple:** **Network Extension (Packet Tunnel)** — stub + entitlement docs only. Required before App Store VPN shipping.

## Size

See [`SIZE.md`](SIZE.md).
