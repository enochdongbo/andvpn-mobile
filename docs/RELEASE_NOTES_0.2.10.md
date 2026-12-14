# AndVPN Mobile 0.2.10

## Android

- Connect using an already imported and saved profile even if the session API
  is unavailable or returns an error. Session start and end are best-effort
  tracking operations; they no longer gate local tunnel connect or disconnect.
- Keep profile/session tracking asynchronous and end a late session if the
  tunnel was disconnected before the tracking request completed.
- The website is still needed to download or refresh profiles and load its
  server catalog; a profile already saved on-device connects without those
  services.
- Update the installed version and user agent to 0.2.10.

## Validation and limitations

- Flutter tests and analysis pass.
- Android APKs are debug-signed for direct GitHub download and sideloading;
  they are not Play Store signing artifacts.
- A live Android device connection and geo-restricted-site test are not
  claimed unless verified separately.
