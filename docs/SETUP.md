# Dev setup

1. Install Flutter stable (or use `D:\coding_env\tools\flutter` once cloned).
2. From this repo:

```bash
flutter create . --project-name andvpn_mobile --org com.andgroupco --platforms=android,ios
flutter pub get
```

`flutter create .` generates `android/` / `ios/` without wiping `lib/`. Then merge ABI-split notes from `android/app/build.gradle.kts.example` into the generated `build.gradle.kts`.

3. Run with API define:

```bash
flutter run --dart-define=ANDVPN_API_BASE_URL=https://vpn.andgroupco.com
```
