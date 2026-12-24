# Distribution artifacts (Android + iOS)

Split ARMv7, ARM64, and x86_64 APKs for direct download and sideload testing.
Production store signing is not configured. **Do not commit** generated engine
binaries — they are built at build time (see [`ENGINE_DROP.md`](ENGINE_DROP.md)).

Public download page: `https://vpn.andgroupco.com/download`  
GitHub releases: `https://github.com/enochdongbo/andvpn-mobile/releases`

## Android — internal APK

Tooling (this machine):

```powershell
cd d:\coding_env\web\andvpn\andvpn-mobile
$env:JAVA_HOME = "D:\Tools\Java21"   # JDK 21 or newer
$env:PATH = "$env:JAVA_HOME\bin;$env:PATH"
$env:PUB_CACHE = "D:\Tools\pub-cache"
$flutter = "D:\Tools\flutter_3.50.1\flutter\bin\flutter.bat"

& $flutter pub get
& $flutter build apk --release --split-per-abi `
  --target-platform android-arm,android-arm64,android-x64 `
  --dart-define=ANDVPN_API_BASE_URL=https://vpn.andgroupco.com `
  --dart-define=ANDVPN_APP_VERSION=0.2.10
```

| Artifact | Path | Use |
|---|---|---|
| **ARMv7 APK** | `build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk` | Internal install / release asset |
| **ARM64 APK** | `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` | Internal install / release asset |
| **x86_64 APK** | `build/app/outputs/flutter-apk/app-x86_64-release.apk` | Emulator / release asset |

Suggested release asset names:

- `AndVPN-<version>-android-armeabi-v7a.apk`
- `AndVPN-<version>-android-arm64-v8a.apk`

Notes:

- Sideload requires “Install unknown apps” for the browser/file manager.
- Until a signed release keystore is configured, local APK builds use the debug
  signing key — internal testing only; not suitable for Play Store distribution.
- No AAB is published until a production release keystore is configured.
- The Xray Android engine is built from pinned sources by the Gradle pre-build
  task; OpenVPN 2 and WireGuard are also bundled.

### OpenVPN source and license

The Android OpenVPN 2 integration uses ICS OpenVPN v0.7.64 under GPLv2 with
additional terms. The original AndVPN Mobile source is GPL-2.0-only; preserve
the public corresponding source, pinned submodule revision, and build scripts
with every binary release. The APK includes the upstream third-party license
page, and the complete GPL text is in [`../LICENSE`](../LICENSE).

### Publish to GitHub Releases

```powershell
gh release create v0.2.10 `
  "build/app/outputs/flutter-apk/app-arm64-v8a-release.apk" `
  "build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk" `
  "build/app/outputs/flutter-apk/app-x86_64-release.apk" `
  --repo enochdongbo/andvpn-mobile `
  --title "AndVPN Mobile v0.2.10 (Android release)" `
  --notes-file docs/RELEASE_NOTES_0.2.10.md
```

Do not pass `--prerelease` for a stable release: the mobile updater queries
GitHub's `/releases/latest`, which excludes prereleases. Verify the release page
and each uploaded APK URL returns successfully after publishing.

The web download page serves Android from GitHub Release assets. The stable
release is marked on GitHub so the existing update feed can find it, but the
debug-key APKs remain for internal sideload testing only.

### Android in-app updates

- The app checks GitHub's stable `/releases/latest` feed. On Android, it picks
  the APK matching the device ABI, downloads it into app-private cache, validates
  the HTTPS response, release size, and APK archive header, then opens Android's
  package installer.
- Android may first require enabling **Allow from this source** for AndVPN.
  Android always requires user confirmation to install; the app cannot silently
  replace itself. After confirmation, Android installs and restarts the app.
- The latest stable release is returned by `/releases/latest`. Existing
  v0.2.1/v0.2.2 installs still need this one-time manual bootstrap because they
  lack the in-app updater; their update action opens the APK download externally.
  Install over the existing app to preserve local profiles and settings.
- After the bootstrap, stable GitHub releases are downloaded and handed to
  Android's installer from AndVPN.
- iOS continues to open the configured App Store/release destination; iOS
  cannot install APKs or self-update from a downloaded package.

## iOS — IPA / TestFlight

Requires **macOS + Xcode + paid Apple Developer Program**. Cannot be produced on
this Windows agent machine. Do **not** claim an IPA or TestFlight build exists
until one of those artifacts is actually uploaded.

```bash
# On macOS, after Apple signing and provisioning are configured:
flutter build ipa --release \
  --dart-define=ANDVPN_API_BASE_URL=https://vpn.andgroupco.com \
  --dart-define=ANDVPN_APP_VERSION=0.2.10
```

| Artifact | Typical path | Use |
|---|---|---|
| **IPA** | `build/ios/ipa/*.ipa` | Ad-hoc / enterprise sideload / Transporter |
| **Archive** | Xcode Organizer `.xcarchive` | TestFlight / App Store |

Suggested asset name: `AndVPN-<version>-ios.ipa`

Honest limits:

- Packet Tunnel manager and extension target are wired, but the provider remains
  fail-closed until entitlement approval and a compatible packet engine are in
  place ([`APPLE_NETWORK_EXTENSION.md`](APPLE_NETWORK_EXTENSION.md)).
- Without NE, App Store VPN claims are not valid; TestFlight can still distribute
  UI + session-API builds for non-tunnel testing once you can sign an IPA.
- Until an IPA is uploaded to Releases or TestFlight, the download page shows
  **iOS · NE pending** (not a downloadable IPA). Do **not** advertise IPA
  downloads from the public site until a signed artifact exists.

### iOS — next human steps (Mac + Apple account)

Full checklist: [`IOS_XCODE_SETUP.md`](IOS_XCODE_SETUP.md). Summary:

1. Enroll / renew **Apple Developer Program** ($99/yr) for the AndVPN team.
2. Enable Packet Tunnel capability and create profiles for Runner + extension.
3. The Packet Tunnel target and manager lifecycle are already wired; set the
   Apple team in Xcode and confirm the actual entitlement files are selected.
4. Add an iOS-compatible packet engine to the extension before claiming VPN
   connectivity.
5. Archive → TestFlight. Optional GitHub Release IPA **only after** it exists.

## Sideload checklist (Android)

1. Build release APK (or grab from GitHub Releases / download page).
2. Copy to device → open → allow unknown sources if prompted. For upgrades,
   install over the existing app; uninstalling clears local profiles/settings.
3. Import `.andvpn` JSON in **Profiles**, select profile, **Connect**.
4. WireGuard uses its bundled backend and requires a peer handshake. Android
   OpenVPN uses the bundled OpenVPN 2 backend and requires a valid reachable
   profile. V2Ray still requires its engine binary; unsupported protocols fail
   closed.
5. WireGuard totals come from peer statistics; OpenVPN totals come from its
   native status service. Other engine totals require engine-owned counters.

## What is not a distribution artifact

- Debug APKs from `flutter run`
- Committed `jniLibs` / fat universal binaries
- Unsigned store listings claiming production VPN before packet loop + routes
