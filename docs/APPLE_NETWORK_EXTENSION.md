# Apple Network Extension (Packet Tunnel)

**Status: engines built in, never run on an iPhone.** The Packet Tunnel
extension has an engine for every connection type (see the iPhone table in
[`PROTOCOLS.md`](PROTOCOLS.md)) and CI builds it unsigned. Running it needs a
paid Apple Developer account: the iOS Simulator cannot run VPN extensions. Do
**not** claim Apple approval or a working connection.

## Hard blockers (cannot finish without Apple / Mac)

1. **Paid Apple Developer Program** membership
2. **Network Extension → Packet Tunnel** capability on the Runner and extension App IDs
3. Provisioning profiles for Runner **and** extension with that entitlement
4. ABI-thinned, iOS-compatible engine binary **inside** the extension process
5. macOS machine with a complete iOS Xcode platform installation to build and sign an IPA

## What exists in the repository

- The `AndVpnPacketTunnel` extension target, embedded in the app
- `PacketTunnelProvider.swift`, which runs WireGuard and disguised WireGuard
  (AmneziaWG), V2Ray (Xray), and OpenVPN, OpenConnect and SoftEther (veepin)
- IKEv2 through the system's own client (`ios/Runner/Ikev2Vpn.swift`)
- The Flutter bridge (`ios/Runner/VpnMethodChannel.swift`) and the entitlement
  files that ask for the Packet Tunnel capability

## Entitlement steps (developer account — docs only)

Do these on a Mac with Xcode + an Apple Developer Program membership. Nothing
here is automated in CI.

1. **App ID**
   - Certificates, Identifiers & Profiles → Identifiers → App IDs.
   - Current Runner bundle id in project: `com.andgroupco.andvpnMobile`.
   - Enable **Network Extensions**.
   - Under Network Extensions, enable **Packet Tunnel Provider**.
2. **Extension App ID**
   - Create a second App ID for the Packet Tunnel extension
     (e.g. `com.andgroupco.andvpnMobile.packet-tunnel`).
   - Same Network Extension → Packet Tunnel capability.
3. **Provisioning**
   - Development + Distribution profiles for **both** App IDs that include the
     Network Extension entitlement.
4. **Xcode signing**
   - Runner + extension targets use those profiles.
   - Entitlement keys:
     - `com.apple.developer.networking.networkextension` = `packet-tunnel-provider`
   - An App Group is not currently used; add it only if the engine later needs shared files/state.
5. **User consent**
   - The app now saves and reloads `NETunnelProviderManager`; the system consent
     prompt appears when `startVPNTunnel` is requested.

Apple may require additional review for VPN apps; entitlement presence ≠ App
Store approval.

## Exact next human steps (Enoch)

See [`IOS_XCODE_SETUP.md`](IOS_XCODE_SETUP.md) and
[`DISTRIBUTION.md`](DISTRIBUTION.md#ios--next-human-steps-mac--apple-account).
