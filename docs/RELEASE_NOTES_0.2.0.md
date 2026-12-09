# AndVPN Mobile 0.2.0

Polished mobile client closer to desktop parity — brand, settings, share, tunnel.

## Shipped

- **Brand / UI:** Desktop blue `#2563eb`, AndVPN mark asset, Connect / Profiles / Settings nav feel, connect orb + traffic strip chips
- **Profiles:** Ping all, sort (incl. ping), rename, share URI / JSON / **QR**
- **Settings:** Real Tunnel / DNS / Routing / Subscription / Speed test / Advanced pages (persisted `network_settings.json`); Language, Appearance, updates
- **Android tunnel:** `TunPacketLoop` traffic counters; engine gets `--tun-fd` / `ANDVPN_TUN_FD`; default route **gated** by Enforce routes + engine mode
- **iOS:** Packet Tunnel scaffold applies network settings then fails closed; NE-pending Connect copy; Info.plist.example; blockers documented
- Locales: en / zh / fr

## Not in this release

- Production Xray/OpenVPN binaries in git
- Full desktop routing-rule CRUD / geo import
- Camera QR import
- App Store / Play listing publish
- iOS Network Extension entitlement + wired Xcode target + signed IPA / TestFlight

## Sideload test (Android)

```powershell
cd d:\coding_env\web\andvpn\andvpn-mobile
$env:PUB_CACHE = "D:\Tools\pub-cache"
$flutter = "D:\Tools\flutter_3.50.1\flutter\bin\flutter.bat"
& $flutter pub get
& $flutter build apk --release --dart-define=ANDVPN_APP_VERSION=0.2.0
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

Optional: drop a ready-marker test engine per `docs/ENGINE_DROP.md` before enabling **Enforce default route**.
