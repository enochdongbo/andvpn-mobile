# iOS Xcode setup (Mac + Apple Developer)

Produce anything that can be **prepared without** a paid Apple account here in
git; **signing / IPA / TestFlight require** membership + a Mac. Do **not** put
IPA download links on the public download page until a real IPA exists.

## What you can do without Apple signing

| Artifact | Where | Notes |
|---|---|---|
| Flutter UI + MethodChannel | this repo | Manager lifecycle is wired; no packet engine yet |
| Packet Tunnel extension target | `ios/Runner.xcodeproj` | Embedded in Runner; provider fails closed |
| Entitlements | Runner + extension `.entitlements` | Apple capability approval and profiles still required |
| Extension Info.plist | `ios/PacketTunnelStub/Info.plist` | Packet Tunnel extension point configured |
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
   - Development + Distribution profiles for both App IDs
6. Confirm the existing `AndVpnPacketTunnel` target is embedded in Runner and
    uses `PacketTunnelStub/Info.plist`.
7. Keep the existing entitlement file paths in Build Settings; Apple must approve
    the Packet Tunnel capability and provisioning profiles must include it. An
    App Group is not currently used.
8. The MethodChannel manager lifecycle is already wired. The extension currently
    fails before changing routes because there is no packet engine.
9. Drop an ABI-thinned iOS-compatible engine into the **extension** target (see
    [`ENGINE_DROP.md`](ENGINE_DROP.md)).
10. Build on a Mac with the iOS Xcode platform installed; archive → Organizer →
     Distribute → App Store Connect / Ad Hoc only after signing prerequisites pass.
11. Optional: attach `AndVPN-<ver>-ios.ipa` to GitHub Releases **only after**
    it exists; keep the public download page as “NE pending” until then.

## Unsigned build smoke on Mac

```bash
flutter build ios --no-codesign \
  --dart-define=ANDVPN_API_BASE_URL=https://vpn.andgroupco.com \
  --dart-define=ANDVPN_APP_VERSION=0.2.3
```

`--no-codesign` checks Runner and extension compilation; it is **not** an
installable IPA or proof that Apple has approved the requested entitlement.

## CI notes

The workflow runs analyze/test/engine hygiene on Ubuntu and builds the unsigned
iOS app plus Packet Tunnel extension on `macos-latest`; see [`CI_IOS.md`](CI_IOS.md).
