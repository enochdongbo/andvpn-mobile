# Desktop → Mobile parity checklist

Walkthrough of **andvpn-desktop** screens/actions vs **andvpn-mobile** 0.2.7+.

Legend: ✅ shipped · ◐ partial · ❌ desktop-only / blocked

## Navigation chrome

| Desktop | Mobile | Status |
|---|---|---|
| Tab: Connect | Bottom nav Connect | ✅ |
| Tab: Profiles | Bottom nav Profiles | ✅ |
| Tab: Servers | Bottom nav Servers | ✅ |
| Tab: Settings | Bottom nav Settings | ✅ |
| Update marquee | Top UpdateMarquee | ✅ |
| Brand mark / `#2563eb` | BrandMark + AndVpnTheme | ✅ |
| AndVPN launcher icon | Generated mipmaps / AppIcon | ✅ |

## Connect

| Capability | Mobile | Status |
|---|---|---|
| Status headline (ready / connecting / connected) | Home status | ✅ |
| Profile pill / device picker | Profile picker sheet | ✅ |
| Protocol selector chip | Protocol picker sheet | ✅ |
| Server selector chip | Server picker sheet (+ Servers tab) | ✅ |
| Scan QR | Camera QR page | ✅ |
| Add profile (+) | Add profile sheet | ✅ |
| Connect / Disconnect | FilledButton + VpnService | ✅ |
| Session duration | Live `mm:ss` / `h:mm:ss` | ✅ |
| Traffic strip (session rx/tx + rates; optional today/packet fields) | `_TrafficStrip` | ✅ |
| Kill switch / DNS / routing chips | Status chips | ✅ |
| Heartbeat | SessionHeartbeat | ✅ |
| Window pin | Desktop-only | ❌ |
| Install-permission sheet | Desktop-only | ❌ |
| V2Ray fallback after tunnel failure | Connect | ◐ (mobile hides setup/auth errors; no connected-but-unusable health signal yet) |

## Profiles

| Capability | Mobile | Status |
|---|---|---|
| List / empty state | ConfigsPage | ✅ |
| Sort (name / protocol / recent / ping) | Sort menu | ✅ |
| Ping all | TCP probe | ✅ |
| Rename | Dialog | ✅ |
| Remove | Confirm + store | ✅ |
| Select active | Tap → select | ✅ |
| Share URI / JSON / QR / export file | Share sheet | ✅ |
| Import file (.andvpn / .conf / .ovpn) | File pick + Open-with | ✅ |
| Import clipboard / paste | Sheet + clipboard | ✅ |
| Import QR camera | QrScanPage | ✅ |
| Import QR image | Image pick in sheet | ✅ |
| Open `.andvpn` association | Android intent + iOS UTI | ✅ |

## Servers

| Capability | Mobile | Status |
|---|---|---|
| Active-profile list; public API catalog; primary-host fallback | `ServersPage` | ✅ |
| Flag / location / protocols / load | List tiles | ✅ |
| Select current server | `ProfileStore.selectServer` | ✅ |
| Live server catalog + primary-host fallback | `ServersPage` | ✅ (catalog informational; profile server selection remains profile-backed) |

## Settings hub

| Desktop subpage | Mobile | Status |
|---|---|---|
| Tunnel | Tunnel settings page | ✅ |
| DNS | DNS settings page | ✅ |
| Routing (+ rule CRUD) | Routing + lite rules | ✅ |
| Subscription | Subscription page | ✅ |
| Speed test | Speed test page | ✅ |
| Advanced | Advanced page | ✅ |
| Language | Language page | ✅ |
| Appearance | Appearance page | ✅ |
| About + check updates | About section | ✅ |
| Privacy link | Opens privacy URL | ✅ |
| Geo assets | Import/download staged in app-private storage | ◐ (mobile engines do not consume staged files yet) |
| Privileged helper status | Desktop-only | ❌ |

## Platform honesty

| Item | Status |
|---|---|
| Android engine-backed TUN | ◐ Engine drop-in contract exists; production engines are not shipped |
| Android traffic counters | ❌ Engine-owned counters are not wired |
| iOS Packet Tunnel production | ❌ scaffold / entitlement |
| In-app update install | ◐ Android downloads the matching APK and opens the system installer; user confirmation required. iOS uses the configured store/release destination. |

## Priorities that must stay

1. AndVPN icon (not Flutter default)
2. `.andvpn` Open-with + intent import
3. QR / file / clipboard import parity
