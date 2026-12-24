# iOS: what to do after the Apple account is renewed

The iOS app and its VPN extension already build on every push, unsigned. The
`ios-signed` job in `.github/workflows/ci.yml` starts signing on `main` once the
four secrets below exist. **It has never run with real Apple credentials**, and
the VPN connections have never been tried on an iPhone.

1. Renew the Apple Developer Program for team `J4BZG4A7D2`.
2. In App Store Connect → Users and Access → Integrations, create an API key
   with the **Admin** role. Download the `.p8` file (offered only once) and keep
   an offline copy.
3. In a terminal signed in to GitHub as the repository owner, run these and
   paste each value when asked:

   ```bash
   gh secret set APPLE_TEAM_ID --repo enochdongbo/andvpn-mobile
   gh secret set APPLE_API_KEY --repo enochdongbo/andvpn-mobile
   gh secret set APPLE_API_ISSUER --repo enochdongbo/andvpn-mobile
   gh secret set APPLE_API_KEY_P8 --repo enochdongbo/andvpn-mobile < path/to/AuthKey.p8
   ```

4. Push to `main` (or re-run the last `ci` run). Signing creates the two app IDs
   (`com.andgroupco.andvpnMobile` and its `.packet-tunnel` extension) if needed.
   If it fails on the Network Extensions capability, switch that capability on
   for both IDs in the developer portal and run again.
5. Upload the `andvpn-ios-ipa` package to TestFlight (Apple's Transporter app),
   install it on an iPhone and try each connection type before any App Store
   submission.

The same four values also let the desktop app's Mac build be signed; it needs
`APPLE_CERTIFICATE` and `APPLE_CERTIFICATE_PASSWORD` as well
(`andvpn-desktop/docs/CODE_SIGNING.md`).
