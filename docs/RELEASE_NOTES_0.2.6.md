# AndVPN Mobile 0.2.6 (Android internal release)

## Changes

- Replace the oversized update-available snackbar with a compact floating
  notice that has visible **Update** and **Later** actions.
- Keep the top update marquee and let **Later** dismiss both notices.
- Localize the new update action in English, Chinese, and French.
- Set the mobile version to 0.2.6 (build 10).

## Distribution limits

- Android APKs use the debug signing key and are for internal sideload testing,
  not Google Play distribution.
- The Android tunnel still requires the optional engine binary for protocol
  traffic; the TUN stub is not a production VPN.
- No signed iOS IPA is included. The iOS deployment target remains 15.0.
