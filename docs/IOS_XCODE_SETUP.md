# iOS Xcode setup (Mac + Apple Developer)

Produce anything that can be **prepared without** a paid Apple account here in
git; **signing / IPA / TestFlight require** membership + a Mac. Do **not** put
IPA download links on the public download page until a real IPA exists.

## What you can do without Apple signing

| Artifact | Where | Notes |
|---|---|---|
| Flutter UI + MethodChannel stub | this repo | Builds on CI (`flutter test` / analyze) |
| Packet Tunnel Swift scaffold | `ios/PacketTunnelStub/` | Not wired into `Runner.xcodeproj` yet |
| Entitlements templates | `*.entitlements.example` | Copy in Xcode after App ID capability |
| Extension Info.plist template | `Info.plist.example` | Merge into NE target |
| This checklist | docs | Exact human steps |

You **cannot** invent a signed IPA on Windows.

## Exact Mac steps (after paid Apple Developer)

1. Install Xcode (stable) + accept license; open once to install components.
2. `cd andvpn-mobile && flutter pub get && flutter precache --ios`
3. Open **`ios/Runner.xcworkspace`** (not `.xcodeproj`).
4. Signing & Capabilities (Runner):
   - Team = your Apple Developer team
   - Bundle ID = `com.andgroupco.andvpnMobile` (or update everywhere consistently)
   - Display name already **AndVPN** (`CFBundleDisplayName`)
5. Certificates, Identifiers & Profiles (developer.apple.com):
   - App ID Runner → **Network Extensions → Packet Tunnel**
   - New App ID `com.andgroupco.andvpnMobile.packet-tunnel` → same capability
   - App Group `group.com.andgroupco.andvpn` on **both**
   - Development + Distribution profiles for both App IDs
6. Xcode → File → New → Target → **Network Extension → Packet Tunnel Provider**
   - Product Name: `AndVpnPacketTunnel`
   - Bundle ID: `com.andgroupco.andvpnMobile.packet-tunnel`
7. Replace generated provider with
   [`ios/PacketTunnelStub/PacketTunnelProvider.swift`](../ios/PacketTunnelStub/PacketTunnelProvider.swift)
8. Merge keys from
   [`ios/PacketTunnelStub/Info.plist.example`](../ios/PacketTunnelStub/Info.plist.example)
9. Apply entitlements:
   - Runner: copy [`Runner.entitlements.example`](../ios/Runner/Runner.entitlements.example)
     → `Runner/Runner.entitlements` and set CODE_SIGN_ENTITLEMENTS
   - Extension: copy
     [`AndVpnPacketTunnel.entitlements.example`](../ios/PacketTunnelStub/AndVpnPacketTunnel.entitlements.example)
10. Flip MethodChannel: stop returning `ne_not_wired`; call
    `VpnMethodChannel.loadOrCreateManager`, `saveToPreferences`, then
    `manager.connection.startVPNTunnel(options:)`.
11. Drop ABI-thinned engine into the **extension** target (see
    [`ENGINE_DROP.md`](ENGINE_DROP.md)).
12. Archive → Organizer → Distribute → App Store Connect / Ad Hoc.
13. Optional: attach `AndVPN-<ver>-ios.ipa` to GitHub Releases **only after**
    it exists; keep the public download page as “NE pending” until then.

## Build without NE (UI-only smoke on Mac)

```bash
flutter build ios --no-codesign \
  --dart-define=ANDVPN_API_BASE_URL=https://vpn.andgroupco.com \
  --dart-define=ANDVPN_APP_VERSION=0.2.1
```

`--no-codesign` proves the Runner compiles; it is **not** an installable IPA.

## CI notes

Ubuntu CI cannot produce iOS archives. Keep Linux CI on analyze/test/engine
hygiene. Optional future: `macos-latest` job with `flutter build ios --no-codesign`
(no secrets required). See [`CI_IOS.md`](CI_IOS.md).
