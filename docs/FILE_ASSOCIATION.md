# `.andvpn` file association (Open with AndVPN)

## Android (sideload APK)

Manifest intent-filters on `MainActivity` register:

| Trigger | What |
|---|---|
| `VIEW` + `content`/`file` + path `*.andvpn` | Files / Downloads open |
| MIME `application/octet-stream`, `application/json`, `text/plain`, `application/x-andvpn`, `application/vnd.andgroupco.andvpn` | Common download MIME types |
| `VIEW` + scheme `andvpn` | Deep link / share URI |
| `SEND` | Share sheet → AndVPN |

Native `IncomingShare` reads the URI / text and Flutter `IncomingImportService` imports via `ProfileImporter` into Profiles.

### Test after install

1. Install the matching `AndVPN-0.2.4-android-armeabi-v7a.apk` or `AndVPN-0.2.4-android-arm64-v8a.apk` over the existing app to preserve profiles/settings. Uninstall only if you intentionally want to erase local app data.
2. Confirm launcher shows the **AndVPN shield**, not the Flutter logo.
3. Download or copy a `.andvpn` JSON profile to Downloads.
4. In Files / Downloads → tap the file → **Open with** → **AndVPN** (AndVPN shield icon).
5. App opens on **Profiles** with a snackbar “Profile imported: …”.
6. In Profiles → **+** → try **Import file**, **Scan QR**, **Upload QR image**, and **paste/clipboard**.
7. Optional: Share the file to AndVPN from another app; or open `andvpn://…` URI.

If “Open with” is missing: reboot once, or clear Defaults for the file type, then reinstall.

## iOS (when IPA exists)

`Info.plist` declares:

- `CFBundleDocumentTypes` — AndVPN Profile / `.andvpn`
- `UTExportedTypeDeclarations` — `com.andgroupco.andvpn.profile`
- `CFBundleURLTypes` — `andvpn://`

`IncomingShare.swift` + Scene/AppDelegate open-URL handlers feed the same Flutter import path. Requires a signed IPA on a Mac; not available from this Windows agent.
