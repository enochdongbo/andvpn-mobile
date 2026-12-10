# iOS CI (no Apple account required)

GitHub Actions covers:

- `flutter analyze`
- `flutter test`
- no committed engine binaries
- unsigned iOS app + embedded Packet Tunnel extension build on `macos-latest`

## What CI cannot do without Apple credentials

| Goal | Needs |
|---|---|
| `flutter build ios --no-codesign` | `macos-latest` runner |
| Signed IPA / TestFlight | Apple certs, profiles, App Store Connect API key |
| Network Extension entitlement check | Paid Developer Program + App ID capability |

## `ios-unsigned` job

Do **not** upload unsigned products as “releases”. Keep IPA publish as a
manual Mac step documented in [`IOS_XCODE_SETUP.md`](IOS_XCODE_SETUP.md).

## Local Mac smoke (developer machine)

```bash
flutter build ios --no-codesign
# or open ios/Runner.xcworkspace and build Runner (Debug)
```

The NE target is wired, but CI cannot grant Apple entitlements or provide an
engine. Local Mac builds also require the matching iOS platform component.
