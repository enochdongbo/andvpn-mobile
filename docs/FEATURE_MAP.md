# Desktop → Mobile feature map

Source: **andvpn-desktop**. Mobile is a **native Flutter client** of the same product: existing web API + on-device tunnel engines. No new backend in this repo.

| Desktop (Tauri + Vue) | Mobile (Flutter) | Notes |
|---|---|---|
| Connect / Home | **Home** tab | Connect CTA; active profile label; tunnel stub |
| Profiles tab (compact, ping ms, Ping all, sort, rename, share QR/URI/JSON) | **Configs** tab | Compact rows, ping placeholder, sort stub, paste import, share sheet (URI/JSON; QR deferred) |
| Settings hub | **Settings** hub | Language + Appearance as separate pages |
| Language + OS locale detect | `AppLocalizations` + override stub | en / zh / fr |
| Appearance | Settings → Appearance | Light / dark / system stubs |
| Session API `https://vpn.andgroupco.com` | `AndVpnApiClient` | start / heartbeat / end + v2 hydrate |
| Bundled Xray / OpenVPN | Engine stubs + MethodChannel | Native VpnService / NE next |
| Install-permission interim sheet | **N/A** on mobile | Platform VPN consent dialogs |

## API (existing web — do not rebuild)

- Default base: `https://vpn.andgroupco.com` (`--dart-define=ANDVPN_API_BASE_URL=…`)
- Privacy: `https://vpn.andgroupco.com/privacy`
- Session: `POST /api/vpn/session/start|heartbeat|end`
- Manifest hydrate: GET `fetchUrl` + `token` (+ `protocols`, `clientType=mobile`)

## Platform entitlements (honest)

- **Android:** `VpnService` + INTERNET; user consent via system VPN dialog — **channel TODO**
- **iOS / Apple:** **Network Extension (Packet Tunnel)** — **not done**. Required before App Store VPN shipping.

## Size

See [`SIZE.md`](SIZE.md).
