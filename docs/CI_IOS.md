# iOS CI notes (no Apple account required)

Linux GitHub Actions (current `ci.yml`) already covers:

- `flutter analyze`
- `flutter test`
- no committed engine binaries

## What CI cannot do without Mac + secrets

| Goal | Needs |
|---|---|
| `flutter build ios --no-codesign` | `macos-latest` runner |
| Signed IPA / TestFlight | Apple certs, profiles, App Store Connect API key |
| Network Extension entitlement check | Paid Developer Program + App ID capability |

## Optional future job (unsigned compile only)

```yaml
  ios-unsigned:
    runs-on: macos-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: "3.50.1"
          channel: stable
      - run: flutter pub get
      - run: flutter build ios --no-codesign --dart-define=ANDVPN_APP_VERSION=0.2.1
```

Do **not** upload unsigned products as “releases”. Keep IPA publish as a
manual Mac step documented in [`IOS_XCODE_SETUP.md`](IOS_XCODE_SETUP.md).

## Local Mac smoke (developer machine)

```bash
flutter build ios --no-codesign
# or open ios/Runner.xcworkspace and build Runner (Debug)
```

NE target wiring is still a human Xcode step — CI will not invent entitlements.
