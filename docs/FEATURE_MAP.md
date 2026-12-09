# Desktop → Mobile feature map

Source: **andvpn-desktop** (~0.1.27+). Mobile is a **native Flutter client** of the same product: existing web API + on-device tunnel engines. No new backend in this repo.

| Desktop (Tauri + Vue) | Mobile (Flutter) | Notes |
|---|---|---|
| Connect / Home | **Home** tab | Connect CTA, status, traffic later |
| Profiles tab (compact, ping ms, Ping all, sort, rename, share QR/URI/JSON) | **Configs** tab | Same IA; share sheets next |
| Settings hub (tunnel / DNS / routing / subscription / speed / advanced) | **Settings** hub | Language vs Appearance split like desktop |
| Language + OS locale detect | `AppLocalizations` + `localeResolutionCallback` | en / zh / fr scaffold |
| Appearance | Settings → Appearance | Theme tokens in `AndVpnTheme` |
| Install-permission interim sheet | **N/A** on mobile | Use platform VPN permission flows (`VpnService.prepare` / NE prompt) |
| Bundled Xray (V2Ray) | `XrayEngine` + ABI-split binary | Platform channel TODO |
| Bundled OpenVPN | `OpenVpnEngine` + ABI-split binary | No “install OpenVPN first” |
| Session API `https://vpn.andgroupco.com` | `ApiConfig` / `AndVpnApiClient` | `--dart-define=ANDVPN_API_BASE_URL=…` |
| Updater / update marquee | Store updates + optional in-app notice | No desktop-style self-updater required |
| WireGuard / OpenConnect / SoftEther / IKEv2 | Later | Desktop-first; mobile prioritizes Xray + OpenVPN |

## API (existing web — do not rebuild)

- Default base: `https://vpn.andgroupco.com` (same as desktop `BASE_URL`)
- Privacy: `https://vpn.andgroupco.com/privacy`
- Session path (from desktop profiles): `/api/vpn/session`
- Auth / subscription / config fetch: consume web API; tunnel stays local

## Platform entitlements (honest)

- **Android:** `VpnService` + INTERNET; user consent via system VPN dialog
- **iOS / Apple:** **Network Extension (Packet Tunnel)** entitlement from Apple Developer — **not done in this scaffold**. Required before App Store VPN shipping.
