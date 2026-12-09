# App Store / Play listing readiness (code-only)

Prep for store consoles. **Publishing** Play / App Store is still a human step.

## Display names

| Platform | Key | Value |
|---|---|---|
| Android | `android:label` / `app_name` | **AndVPN** |
| iOS | `CFBundleDisplayName` | **AndVPN** |
| iOS | `CFBundleName` | **AndVPN** |
| Extension (template) | `CFBundleDisplayName` | **AndVPN Tunnel** |

## Icons

| Platform | Location |
|---|---|
| Android launcher | `android/app/src/main/res/mipmap-*/ic_launcher.png` |
| iOS App Icon | `ios/Runner/Assets.xcassets/AppIcon.appiconset/` |
| Brand mark (in-app) | `assets/branding/andvpn-mark.png` |

Replace with final marketing art before store submit; keep filenames.

## Android permissions (honest copy)

Declared in `AndroidManifest.xml`:

| Permission | User-facing reason |
|---|---|
| `INTERNET` | Reach AndVPN session API + endpoints |
| `FOREGROUND_SERVICE` / `SPECIAL_USE` | Keep VPN tunnel service alive |
| `POST_NOTIFICATIONS` | Show active tunnel notification |
| VPN (`BIND_VPN_SERVICE`) | System VPN consent dialog |

Play Console Data safety / permissions declarations should match the above.
Camera is requested for in-app QR scan (`CAMERA` / `NSCameraUsageDescription`). Photo library is used only when the user picks a QR image.

## iOS usage strings (Info.plist)

| Key | Suggested string |
|---|---|
| *(none for camera)* | Camera QR scan not shipped — paste import only |
| Local network (if added later) | “AndVPN discovers local share endpoints when Proxy share is enabled.” |

VPN / Network Extension consent uses the system VPN UI — no custom
`NS*` string for that. After NE is wired, App Review notes should mention
Packet Tunnel + App Group `group.com.andgroupco.andvpn`.

## Privacy policy

`https://vpn.andgroupco.com/privacy` (same as desktop / Settings → Privacy).

## Version / build

Keep `pubspec.yaml` `version:` and `--dart-define=ANDVPN_APP_VERSION=` aligned
with the GitHub Release tag. Play / ASC version codes must increase monotonically.

## Still blocked for store VPN claims

- **Play:** production engine packaging + Play VPN policy review
- **App Store:** Network Extension entitlement + signed IPA + VPN review
