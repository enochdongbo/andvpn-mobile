# Connection types: status and plan

Updated 24 December 2026. Goal: every type works in the 0.3.0 release.

**Rule:** a type is "proven" only after a real phone connects with it and opens
a website that is otherwise blocked. Nothing is called working before that.

## Android status

| Type | In the app | Real phone, this version | Server ready |
|---|---|---|---|
| V2Ray | Yes | Not yet (0.2.10 works, owner) | Yes |
| OpenVPN | Yes | Not yet (0.2.10 works on some networks) | Yes |
| WireGuard | Yes | No: the server gave no reply on 24 December | Being fixed |
| Disguised WireGuard | Yes, shown as "WireGuard Plus" | No | On since 24 December (UDP 51830) |
| IKEv2 | Code written, Android 11+ | No | No accounts yet |
| OpenConnect | Yes | No | No accounts yet |
| SoftEther | Yes, but the app refuses the server's self-signed certificate | No | No users yet; needs its public certificate |

## How each one is built

| Type | Library | Licence | Work left in the app |
|---|---|---|---|
| V2Ray | Xray-core through AndroidLibXrayLite | MPL-2.0; binding LGPL-3.0 | Phone test |
| OpenVPN | ICS OpenVPN 0.7.64 | GPL-2.0 with extra terms | Phone test |
| WireGuard and disguised WireGuard | amneziawg-android v3.1.20260814, engine only | Apache-2.0; Go engine MIT | Phone test |
| IKEv2 | Built into Android 11 and later | None needed | Phone test |
| OpenConnect | libopenconnect 9.21 with its own Java binding, built by `scripts/build-libopenconnect.sh` | LGPL-2.1; GMP and Nettle under their GPL-2.0-or-later option | Phone test |
| SoftEther | Client code from kittoku/Minimum-VPN-Client-for-SoftEther-VPN, in `kittoku/mvc`, with a server identity check added | Apache-2.0 | Phone test |

Licence point for the owner: this app is GPL-2.0-only, but it already uses
Apache-2.0 (WireGuard) and LGPL-3.0 (V2Ray binding) libraries, which do not
combine cleanly with "version 2 only". ICS OpenVPN allows later GPL versions and
Apache-2.0 libraries. Moving our own code to GPL-3.0-or-later looks like the
simplest fix. The owner decides; this is not legal advice.

## What each type needs from the server and site

| Type | Need |
|---|---|
| Disguised WireGuard | A second service on its own UDP port (planned 51830), and a profile entry `AMNEZIAWG`: wg-quick text with Jc, Jmin, Jmax, S1, S2, H1-H4. S3, S4 and I1-I5 also pass through |
| IKEv2 | One login per device and a public certificate. The profile needs `AuthName` and `AuthPassword`; the app reads both |
| OpenConnect | One account per device and a certificate phones trust, for the name in `server =`. The app reads `server`, `port`, `user` and `password` |
| SoftEther | One user per device, SecureNAT on, and a certificate phones trust, for the name in `Hostname`. The app reads `Hostname`, `Port`, `HubName`, `Username` and `PlainPassword` |

Networks that block UDP also block WireGuard and IKEv2, whatever the app does.
OpenConnect and SoftEther need TCP 443 to have a good chance there.

## iPhone and iPad

The tunnel compiles for iPhone but has never run on one. Installing it needs an
active Apple Developer account.

| Type | In the app | Real iPhone | How |
|---|---|---|---|
| V2Ray | Yes | No | Xray, in `ios/TunnelEngine` |
| WireGuard, disguised WireGuard | Yes | No | AmneziaWG, in `ios/TunnelEngine` |
| IKEv2 | Yes | No | Built into iOS |
| OpenVPN | No | No | The old app used OpenVPNAdapter, AGPL-3.0: check against our licence and App Store terms first |
| OpenConnect | No | No | libopenconnect, LGPL-2.1: same check |
| SoftEther | No | No | No ready iOS library found |

An iOS tunnel may use about 50 MB of memory. V2Ray is limited to 30 MB; whether
it stays inside that must be measured on a real iPhone.

What only the owner can do:

1. Renew the Apple Developer Program membership.
2. In Xcode, Settings, Accounts: sign in with that Apple Account.
3. For the App Store or TestFlight: accept new agreements in App Store Connect.

Apple reviews VPN apps, asks for a company account and removes VPN apps from the
China App Store. People there need TestFlight or an account from another region.

## Release signing (Android)

Versions 0.2.7, 0.2.9 and 0.2.10 are all signed with one debug key, SHA-256
`61763bf6b06fcd5089faa9f61fed6abf2377e7739bec3e795ee887a83bb77f9c`. It is the
`debug.keystore` of the computer that built them. Android refuses an update signed
with any other key. Sign 0.3.0 with that key, keep a safe copy, and never commit it.
