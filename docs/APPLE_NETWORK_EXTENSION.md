# Apple Network Extension (Packet Tunnel)

**Status: scaffold wired, not production-ready.** The Runner project embeds a
Packet Tunnel target and the iOS bridge uses `NETunnelProviderManager` for
setup, start, stop, and status. The provider deliberately fails closed before
applying network settings because no packet engine is present. Do **not** claim
Apple entitlement approval or production VPN support.

## Hard blockers (cannot finish without Apple / Mac)

1. **Paid Apple Developer Program** membership
2. **Network Extension → Packet Tunnel** capability on the Runner and extension App IDs
3. Provisioning profiles for Runner **and** extension with that entitlement
4. ABI-thinned, iOS-compatible engine binary **inside** the extension process
5. macOS machine with a complete iOS Xcode platform installation to build and sign an IPA

## What exists in-repo (no paid account required)

- Embedded `AndVpnPacketTunnel` extension target in `Runner.xcodeproj`
- Flutter bridge (`ios/Runner/VpnMethodChannel.swift`) saves/reloads the manager, starts the system tunnel, waits for a real connection state, and exposes stop/status
- [`ios/PacketTunnelStub/PacketTunnelProvider.swift`](../ios/PacketTunnelStub/PacketTunnelProvider.swift) fails before applying routes until a packet engine exists
- Runner and extension entitlement files request Packet Tunnel capability; Apple approval and matching profiles are still required
- Extension [`Info.plist`](../ios/PacketTunnelStub/Info.plist) declares the Packet Tunnel extension point
- Flutter UI: Connect / Profiles / Settings parity with Android; iOS shows NE-pending copy when Connect is tapped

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
6. **Engine inside the extension**
   - ABI-thinned binary in the extension process only — see [`ENGINE_DROP.md`](ENGINE_DROP.md).

Apple may require additional review for VPN apps; entitlement presence ≠ App
Store approval.

## Wire-up notes (Mac + Xcode)

The target, extension Info.plist, entitlement files, and manager lifecycle are
already wired in the project. Set the Apple team and approved profiles, then
provide an iOS-compatible packet engine. Until the extension owns packets it
fails before applying routes, and Flutter must not report `connected`.

Until entitlement approval and a packet engine are in place, Flutter reports a
failed connection and the provider applies no routes. Desktop Mac
OpenVPN-bundle work is separate and does not unblock this mobile track.

## Exact next human steps (Enoch)

See [`IOS_XCODE_SETUP.md`](IOS_XCODE_SETUP.md) and
[`DISTRIBUTION.md`](DISTRIBUTION.md#ios--next-human-steps-mac--apple-account).
