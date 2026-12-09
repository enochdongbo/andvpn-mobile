# Distribution artifacts (Android + iOS)

Lean release builds for sideload / store upload. **Do not commit** engine `.so` /
extension binaries — drop them at build time (see [`ENGINE_DROP.md`](ENGINE_DROP.md)).

Public download page: `https://vpn.andgroupco.com/download`  
GitHub releases: `https://github.com/enochdongbo/andvpn-mobile/releases`

## Android — APK / AAB

Tooling (this machine):

```powershell
cd d:\coding_env\web\andvpn\andvpn-mobile
$env:PUB_CACHE = "D:\Tools\pub-cache"
$flutter = "D:\Tools\flutter_3.50.1\flutter\bin\flutter.bat"

& $flutter pub get
& $flutter build apk --release `
  --dart-define=ANDVPN_API_BASE_URL=https://vpn.andgroupco.com
& $flutter build appbundle --release `
  --dart-define=ANDVPN_API_BASE_URL=https://vpn.andgroupco.com
```

| Artifact | Path | Use |
|---|---|---|
| **APK** (sideload) | `build/app/outputs/flutter-apk/app-release.apk` | Direct install / GitHub Releases / site beta |
| **AAB** (Play) | `build/app/outputs/bundle/release/app-release.aab` | Google Play upload |

Suggested release asset names:

- `AndVPN-<version>-android.apk`
- `AndVPN-<version>-android.aab`

Notes:

- Prefer **AAB + ABI splits** for store size; ship `armeabi-v7a` + `arm64-v8a`.
- Sideload requires “Install unknown apps” for the browser/file manager.
- Until a signed release keystore is configured, local builds use the debug or
  Flutter default signing — fine for internal testers only.
- Optional: drop engines under `android/app/src/main/jniLibs/<abi>/` **before**
  building if you want engine mode in that APK (keeps git clean).

### Publish to GitHub Releases

```powershell
gh release create v0.2.0 `
  "build/app/outputs/flutter-apk/app-release.apk#AndVPN-0.2.0-android.apk" `
  --repo enochdongbo/andvpn-mobile `
  --title "AndVPN Mobile v0.2.0" `
  --notes-file docs/RELEASE_NOTES_0.2.0.md
```


The web download page prefers GitHub APK/AAB assets; otherwise it falls back to
the site static beta (`/andvpn-android-beta.apk`) when present.

## iOS — IPA / TestFlight

Requires **macOS + Xcode + paid Apple Developer Program**. Cannot be produced on
this Windows agent machine. Do **not** claim an IPA or TestFlight build exists
until one of those artifacts is actually uploaded.

```bash
# On a Mac, after signing + (optionally) NE target are configured:
flutter build ipa --release \
  --dart-define=ANDVPN_API_BASE_URL=https://vpn.andgroupco.com \
  --dart-define=ANDVPN_APP_VERSION=0.2.0
```

| Artifact | Typical path | Use |
|---|---|---|
| **IPA** | `build/ios/ipa/*.ipa` | Ad-hoc / enterprise sideload / Transporter |
| **Archive** | Xcode Organizer `.xcarchive` | TestFlight / App Store |

Suggested asset name: `AndVPN-<version>-ios.ipa`

Honest limits:

- Packet Tunnel / Network Extension is **stub only** until entitlement +
  extension are wired ([`APPLE_NETWORK_EXTENSION.md`](APPLE_NETWORK_EXTENSION.md)).
- Without NE, App Store VPN claims are not valid; TestFlight can still distribute
  UI + session-API builds for non-tunnel testing once you can sign an IPA.
- Until an IPA is uploaded to Releases or TestFlight, the download page shows
  **iOS · NE pending** (not a downloadable IPA).

### iOS — next human steps (Mac + Apple account)

1. Enroll / renew **Apple Developer Program** ($99/yr) for the AndVPN team.
2. In Certificates, Identifiers & Profiles:
   - App ID `com.andgroupco.andvpnMobile` → enable **Network Extensions → Packet Tunnel**.
   - Create extension App ID (e.g. `com.andgroupco.andvpnMobile.packet-tunnel`) with the same capability.
   - Create App Group `group.com.andgroupco.andvpn` and attach to both.
   - Create Development + Distribution profiles for both App IDs.
3. On a Mac: open `ios/Runner.xcworkspace` in Xcode.
4. File → New → Target → **Packet Tunnel Provider**; name `AndVpnPacketTunnel`.
5. Replace generated provider with [`ios/PacketTunnelStub/PacketTunnelProvider.swift`](../ios/PacketTunnelStub/PacketTunnelProvider.swift); merge [`Info.plist.example`](../ios/PacketTunnelStub/Info.plist.example).
6. Apply `*.entitlements.example` to Runner + extension; set team + profiles.
7. Update `VpnMethodChannel.swift` to use `NETunnelProviderManager` (stop returning `ne_not_wired`).
8. Archive → Upload to App Store Connect → enable **TestFlight** internal testers.
9. Optional: attach `AndVPN-<ver>-ios.ipa` to the GitHub Release so
   `vpn.andgroupco.com/download` switches from “NE pending” to Download IPA.

## Sideload checklist (Android)

1. Build release APK (or grab from GitHub Releases / download page).
2. Copy to device → open → allow unknown sources if prompted.
3. Import `.andvpn` JSON in **Profiles**, select profile, **Connect**.
4. Expect: system VPN consent → API session + TUN (engine only if dropped).
5. Traffic strip shows stub zeros until the packet loop reports counters.

## What is not a distribution artifact

- Debug APKs from `flutter run`
- Committed `jniLibs` / fat universal binaries
- Unsigned store listings claiming production VPN before packet loop + routes
