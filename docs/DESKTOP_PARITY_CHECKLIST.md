# Desktop ↔ Mobile parity checklist

Source walkthrough: `andvpn-desktop` (Vue + Tauri) vs `andvpn-mobile` (Flutter).  
Statuses: **Done** · **Partial** · **Missing** · **Blocked** (platform / desktop-only; UI stub noted when present).

Counts (after mobile settings/share pass): **Done 92** · **Partial 10** · **Missing 0** · **Blocked 6**

Layout rule: mobile mirrors desktop information architecture and Connect/Profiles/Servers/Settings chrome (brand-row actions, connect orb, chips under orb, settings hub groups) — not a different product IA.

---

## L. Layout / format match (desktop chrome)

| # | Desktop layout | Mobile | Status | Notes |
|---|---|---|---|---|
| L1 | Brand row + QR/Add on right | Connect header | Done | BrandMark + AndVPN + icons |
| L2 | Tagline + profile pill | Tagline row | Done | |
| L3 | Centered status + subtitle | Connect | Done | |
| L4 | Circular Connect/Disconnect orb | `_ConnectOrb` | Done | Primary CTA; no separate bottom bar button |
| L5 | Protocol/server chips under orb | Selector chips | Done | Pill chips with uppercase labels |
| L6 | Status chips (kill/DNS/routing) | Wrap chips | Done | |
| L7 | Traffic panel + duration | Traffic strip | Done | Session totals/rates; daily and packet fields render only when native reports them |
| L8 | Subscription card + privacy/version foot | Connect foot | Done | |
| L9 | Profiles toolbar (sort/ping/add) | AppBar actions + FAB | Done | |
| L10 | Servers list rows (flag/load) | ServersPage | Done | |
| L11 | Settings hub Network/App/About groups | SettingsPage | Done | |

## A. Chrome / navigation

| # | Desktop item | Mobile | Status | Notes |
|---|---|---|---|---|
| A1 | Brand “AndVPN” | BrandMark + title | Done | `#2563eb` theme |
| A2 | Tagline | Connect header | Done | |
| A3 | Tab Connect | Bottom nav | Done | |
| A4 | Tab Profiles | Bottom nav | Done | |
| A5 | Tab Servers | Bottom nav | Done | |
| A6 | Tab Settings | Bottom nav | Done | |
| A7 | Update marquee | UpdateMarquee | Done | Opens Releases URL |
| A8 | AndVPN launcher / splash icon | mipmap + AppIcon | Done | Not Flutter logo |
| A9 | Light / dark / system theme | Appearance page | Done | |
| A10 | en / zh / fr + system locale | Language page | Done | |

## B. Connect

| # | Desktop item | Mobile | Status | Notes |
|---|---|---|---|---|
| B1 | Status ready / connecting / connected / failed | Home headline | Done | |
| B2 | Profile pill / switch profile | Profile picker sheet | Done | |
| B3 | Protocol selector chip | Protocol picker sheet | Done | Accents + configured/planned |
| B4 | Server selector chip | Server picker sheet | Done | |
| B5 | Scan QR (header) | Icon → QrScanPage | Done | |
| B6 | Add profile (header) | Icon → Add sheet | Done | |
| B7 | Connect / Disconnect CTA | Circular orb | Done | Desktop connect-btn |
| B8 | Session duration | Live timer in traffic heading | Done | |
| B9 | Kill / DNS / Routing chips | Status chips | Done | |
| B10 | Traffic: rx/tx rates | Traffic panel | Done | |
| B11 | Traffic: session totals | Traffic panel | Done | |
| B12 | Traffic: today totals | Traffic panel | Partial | UI displays optional native counters; Android/iOS do not report daily totals yet |
| B13 | Traffic: packets | Traffic panel | Partial | UI displays optional native counters; current Android/iOS channels do not report packet counts |
| B14 | Subscription card (expiry) | SubscriptionCard | Done | |
| B15 | Empty subscription → Import CTA | SubscriptionCard | Done | |
| B16 | Privacy Policy foot link | Connect foot | Done | |
| B17 | Version foot line | Connect foot | Done | |
| B18 | V2Ray fallback button | Connect | Partial | Offered after tunnel failure except setup/auth errors; native tunnel usability signal is limited |
| B19 | Planned-protocol banner | Protocol picker labels | Partial | Chip uses planned/configured |
| B20 | Tunnel health warn | — | Partial | Footnote covers Android/iOS honesty |
| B21 | Window pin | — | Blocked | Desktop-only |
| B22 | Install-permission sheet | — | Blocked | Desktop unsigned-install flow |

## C. Profiles

| # | Desktop item | Mobile | Status | Notes |
|---|---|---|---|---|
| C1 | Title + subtitle | AppBar + subtitle | Done | |
| C2 | List / empty + Import CTA | ConfigsPage | Done | |
| C3 | Active indicator | Selected + radio icon | Done | |
| C4 | Sort cycle (default/name/ping) | Sort menu | Done | Extra sorts (protocol/recent) OK |
| C5 | Ping / Ping all | TCP ping | Done | |
| C6 | Rename | Dialog | Done | |
| C7 | Remove + confirm | Dialog | Done | |
| C8 | Share sheet | Share sheet | Done | |
| C9 | Expiry line on row | Expiry headline | Done | |
| C10 | Protocol count / host mask | Subtitle proto · masked host | Done | `maskHost` |
| C11 | Switch-while-connected confirm | Confirm dialog | Done | Soft unlock + select; reconnect on Connect |
| C12 | Rename blocked while connected | SnackBar block | Done | |

## D. Import / Open-with / QR

| # | Desktop item | Mobile | Status | Notes |
|---|---|---|---|---|
| D1 | Import file .andvpn/.conf/.ovpn | Add sheet + FilePick | Done | |
| D2 | Open-with / file association | Android intents + iOS UTI | Done | |
| D3 | Camera QR scan | mobile_scanner | Done | |
| D4 | Upload QR image | Add sheet | Done | |
| D5 | Paste config / andvpn:// | Add sheet | Done | |
| D6 | Clipboard paste | Clipboard action | Done | |
| D7 | Share URI import | IncomingShare | Done | |

## E. Share / export

| # | Desktop item | Mobile | Status | Notes |
|---|---|---|---|---|
| E1 | Copy URI | Share sheet | Done | |
| E2 | Copy AndVPN JSON | Share sheet | Done | |
| E3 | Export .andvpn file | System share | Done | |
| E4 | Show QR | Share sheet QR | Done | |
| E5 | Copy protocol-specific config | Share sheet | Done | Separate copy action for each non-empty protocol config |

## F. Servers

| # | Desktop item | Mobile | Status | Notes |
|---|---|---|---|---|
| F1 | Title Locations + subtitle | Servers page | Done | |
| F2 | Flag / name / location / protocols | List tiles | Done | |
| F3 | Load label | Trailing load | Done | |
| F4 | Current mark + select | selectServer | Done | |
| F5 | Demo / API placeholder servers | ServersPage + public catalog API | Done | Profile list first; API catalog second; desktop-equivalent primary-host fallback on failure; API rows are informational |

## G. Settings hub

| # | Desktop item | Mobile | Status | Notes |
|---|---|---|---|---|
| G1 | Hub hint | Settings intro | Done | |
| G2 | Group Network | Section label | Done | |
| G3 | Group App | Section label | Done | |
| G4 | Tunnel subpage | Tunnel page | Done | |
| G5 | DNS subpage | DNS page | Done | |
| G6 | Routing subpage | Routing page | Done | |
| G7 | Subscription opts | Subscription page | Done | |
| G8 | Speed test opts | Speed test page | Done | |
| G9 | Advanced | Advanced page | Done | |
| G10 | Language | Language page | Done | |
| G11 | Appearance | Appearance page | Done | |
| G12 | About | About page | Done | |
| G13 | Check for updates | About / hub | Done | |

## H. Settings detail controls

| # | Desktop item | Mobile | Status | Notes |
|---|---|---|---|---|
| H1 | Kill switch / enforce / include all / local | Tunnel toggles | Done | |
| H2 | FakeDNS / apply V2Ray / OpenVPN DNS | DNS toggles | Done | |
| H3 | Query strategy / remote / domestic | DNS fields | Done | |
| H4 | DNS log / disable cache / fallback opts | DNS options | Done | Persisted; engine apply best-effort |
| H5 | Add DNS server list CRUD | DNS page | Partial | List CRUD persists locally; custom server list is not yet consumed by mobile engines |
| H6 | Domain strategy / manage rules | Routing | Done | |
| H7 | Rule CRUD domains/IPs/action | Routing dialog | Done | |
| H8 | Rule geosite/geoip/port/protocol/network fields | Routing rule editor | Partial | Full editor and model; native bridge/engine application is not wired for all protocols |
| H9 | Geo assets import/download | Geo assets section | Partial | Local `.dat` and HTTPS imports plus latest upstream downloads stage validated `geoip.dat`/`geosite.dat` in app-private storage; mobile engines do not consume them yet |
| H10 | Sub auto-update / announcements / HWID / UA | Subscription page | Done | |
| H11 | Speed method / timeout / concurrent / endpoint | Speed page | Done | |
| H12 | Proxy share + port / on-demand | Advanced | Done | Scaffold like desktop |
| H13 | About company body + website | About page | Done | |
| H14 | Privileges / Helper grant | About stubs | Blocked | Mobile: VPN permission dialog; helper N/A |
| H15 | Privacy open in browser | About + Connect | Done | |
| H16 | API host + version + protocols | About | Done | |

## I. Platform / engines / updates

| # | Desktop item | Mobile | Status | Notes |
|---|---|---|---|---|
| I1 | Session start/heartbeat/end API | AndVpnApiClient | Done | |
| I2 | Bundled engines | ENGINE_DROP | Partial | Drop-in; not shipped in git |
| I3 | Auto-updater download/restart | Marquee → Releases | Partial | No in-app install/restart |
| I4 | Android engine-backed TUN | Native | Partial | Fails closed without engine; production engines not shipped |
| I8 | Android traffic counters | Native | Blocked | Must use engine-owned stats, not a second TUN reader |
| I5 | iOS Packet Tunnel live | NE scaffold | Blocked | Entitlement + Xcode NE |
| I6 | Privileged desktop helper | — | Blocked | Desktop-only |
| I7 | Geo asset file apply via helper | Staged files only | Blocked | Android/iOS tunnel engines do not read staged Geo files yet |

---

## Priority invariants (must stay Done)

1. AndVPN icon (not Flutter default) — **Done**
2. `.andvpn` Open-with + intent import — **Done**
3. QR / file / clipboard import — **Done**
