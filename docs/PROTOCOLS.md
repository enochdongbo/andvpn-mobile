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
| Disguised WireGuard | No, planned | No | No, format to be agreed |
| IKEv2 | Code written, Android 11+ | No | No accounts yet |
| OpenConnect | No, planned | No | No accounts yet |
| SoftEther | No, planned | No | No users yet |

## How each one is built

| Type | Library | Licence | Work left in the app |
|---|---|---|---|
| V2Ray | Xray-core through AndroidLibXrayLite | MPL-2.0; binding LGPL-3.0 | Phone test |
| OpenVPN | ICS OpenVPN 0.7.64 | GPL-2.0 with extra terms | Phone test |
| WireGuard and disguised WireGuard | amneziawg-android v3.1.20260814, replaces the current WireGuard library | Apache-2.0; Go engine MIT; tools GPL-2.0 | Swap the library, read the extra settings, add to Automatic |
| IKEv2 | Built into Android 11 and later | None needed | Phone test |
| OpenConnect | libopenconnect with its own Java binding, built from source | LGPL-2.1; GMP and Nettle under their GPL-2.0-or-later option | Build the library, write the engine, read login and certificate from the profile |
| SoftEther | Client code from kittoku/Minimum-VPN-Client-for-SoftEther-VPN, or SoftEther's SSTP mode with kittoku/Open-SSTP-Client | Apache-2.0, or MIT | Choose one after a server test, write the engine, read the login from the profile |

Licence point for the owner: this app is GPL-2.0-only, but it already uses
Apache-2.0 (WireGuard) and LGPL-3.0 (V2Ray binding) libraries, which do not
combine cleanly with "version 2 only". ICS OpenVPN allows later GPL versions and
Apache-2.0 libraries. Moving our own code to GPL-3.0-or-later looks like the
simplest fix. The owner decides; this is not legal advice.

## What each type needs from the server and site

| Type | Need |
|---|---|
| Disguised WireGuard | A second WireGuard service with the extra settings, and its own profile entry |
| IKEv2 | One login or key per device. Today all devices would share one key |
| OpenConnect | One account per device, a certificate phones trust, and the password in the profile. Today the profile has none |
| SoftEther | One user per device, SecureNAT with DHCP on, and the password in the profile. Today the profile has none |

Networks that block UDP also block WireGuard and IKEv2, whatever the app does.
OpenConnect and SoftEther need TCP 443 to have a good chance there.

## iPhone and iPad

No type can connect on iOS today. The app has only a placeholder there. All of
them need a paid Apple Developer account, the Network Extension capability and
an engine inside the extension.

| Type | Possible on iOS |
|---|---|
| IKEv2 | Yes, built into iOS |
| WireGuard, disguised WireGuard | Yes, with the Apple versions of those libraries |
| V2Ray | Yes, with an Xray build for iOS |
| OpenVPN, OpenConnect | Technically yes; library licences must be checked against App Store terms |
| SoftEther | No ready iOS library found |
