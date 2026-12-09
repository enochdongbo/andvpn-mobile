# AndVPN Mobile 0.2.1

Desktop-parity polish for Android; stronger iOS NE scaffold (still fail-closed).

## Android

- **Launcher / splash icons** — replaced Flutter default logo with AndVPN shield (mipmap densities + adaptive icon + splash mark); iOS AppIcon / LaunchImage updated too
- **Open with AndVPN** — Android intent-filters for `.andvpn` / `andvpn://` / Share; imports into Profiles (see [`FILE_ASSOCIATION.md`](FILE_ASSOCIATION.md)). Uninstall old APK once before reinstalling.
- **Add profile sheet (desktop parity)** — Import file `.andvpn`/`.conf`/`.ovpn`, **camera QR scan**, **QR image upload**, paste + clipboard
- Connect row: QR + Add buttons; share sheet can **export .andvpn** via system share
- **4-tab IA** — Connect · Profiles · Servers · Settings (desktop parity)
- **Connect layout match** — brand-row QR/Add, profile pill, circular Connect orb, chips under orb, traffic + subscription foot (desktop chrome)
- Profiles: masked host, switch-while-connected confirm, rename blocked while connected
- Settings hub grouped Network / App / About with subpage hints
- Full checklist: [`DESKTOP_PARITY_CHECKLIST.md`](DESKTOP_PARITY_CHECKLIST.md) (**Done 68 · Partial 10 · Missing 0 · Blocked 11**)
- **Routing CRUD lite** — add / edit / reorder / enable rules (domains, IPs, proxy|direct|block); persisted in `network_settings.json`; passed as `routingRules` tunnel extras
- **Traffic strip** — live badge + session Σ when the packet loop reports counters
- Store strings: `app_name`, notification channel copy; display name **AndVPN**

## iOS (no IPA — Windows cannot sign)

- Stronger Packet Tunnel scaffold (App Group prefs, DNS/enforce sketch, JSON `handleAppMessage`)
- `VpnMethodChannel` documents `NETunnelProviderManager` helper + shared prefs write
- `CFBundleName` → AndVPN; `andvpn://` URL type; **CFBundleDocumentTypes** + **UTExportedTypeDeclarations** for `.andvpn`
- Docs: [`IOS_XCODE_SETUP.md`](IOS_XCODE_SETUP.md), [`CI_IOS.md`](CI_IOS.md), [`STORE_LISTING.md`](STORE_LISTING.md), [`FILE_ASSOCIATION.md`](FILE_ASSOCIATION.md)

## Not in this release

- Production Xray/OpenVPN binaries in git
- Geo asset import UI
- Apple Network Extension entitlement + wired Xcode NE target + signed IPA / TestFlight
- Play Store publish

## Sideload (Android)

```powershell
cd d:\coding_env\web\andvpn\andvpn-mobile
$env:PUB_CACHE = "D:\Tools\pub-cache"
$flutter = "D:\Tools\flutter_3.50.1\flutter\bin\flutter.bat"
& $flutter build apk --release --dart-define=ANDVPN_APP_VERSION=0.2.1
```
