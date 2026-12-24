# AndVPN Mobile 0.3.0

## Android

- Connecting can no longer spin without end. Every attempt has a time limit, and
  there is a **Cancel** button.
- Plain error messages, in English, Chinese and French, say what to try next.
- Developer text is gone from the home screen and the notification.
- **Automatic** mode: when one connection type gets no answer, the app tries the
  next (V2Ray, OpenVPN, WireGuard, IKEv2) and shows which one is in use.
- Pick another type while connected and the app reconnects with it.
- New, still being tested: **IKEv2**, using the VPN built into Android 11 and
  later. It needs the server to have your account set up.
- OpenConnect and SoftEther are shown as not supported yet.
- The app only claims `.andvpn` files, not other apps' VPN files.

## iPhone and iPad

Connecting is not available yet. There is no iOS download in this release.
