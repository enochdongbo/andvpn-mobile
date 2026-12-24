# Connection types: status and plan

Updated 24 December 2026. Goal: every type works in the 0.3.0 release.

**Rule:** a type is "proven" only after a real phone connects with it and opens
a website that is otherwise blocked. Nothing is called working before that.

## Android status

| Type | In the app | Real phone, this version | Server ready |
|---|---|---|---|
| V2Ray | Yes | **Yes** (owner, 25 December) | Yes |
| OpenVPN | Yes | **Yes** (owner, 25 December) | Yes |
| WireGuard | Yes | No: the server gave no reply on 24 December | Being fixed |
| Disguised WireGuard | Yes, shown as "WireGuard Plus" | **Yes** (owner, 25 December) | On since 24 December (UDP 51830) |
| IKEv2 | Yes, Android 11+ | **Yes** (owner, 25 December) | On since 24 December, one login per device |
| OpenConnect | Yes | **Yes** (owner, 25 December) | On since 24 December (TCP 8443) |
| SoftEther | Yes | **Yes** (owner, 25 December) | 4.44 with a public certificate since 25 December (TCP 5555 and 5443) |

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

The app compiles for iPhone but has never run on one. Installing it needs an
active Apple Developer account.

| Type | In the app | Tested against real server software | Real iPhone | Engine |
|---|---|---|---|---|
| V2Ray | Yes | No | No | Xray |
| WireGuard, disguised WireGuard | Yes | No | No | AmneziaWG |
| IKEv2 | Yes | No | No | Built into iOS |
| OpenVPN | Yes | Yes, OpenVPN server | No | veepin, MIT |
| OpenConnect | Yes | Yes, ocserv | No | veepin, MIT |
| SoftEther | Yes, through its SSTP mode | Yes, SoftEther 4.38 and 4.44 (our server). Fails with 5.01 | No | veepin, MIT |

The last three run in GitHub's `login-engines` job on every push: sign in, send
a ping through the tunnel, refuse an untrusted certificate and, for OpenConnect
and SoftEther, a wrong password. OpenVPN also proves it can renew a session.

veepin is young and mostly one person's work. Review it, or replace it, before
many people depend on it. OpenVPN over TCP is not supported on iPhone.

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
