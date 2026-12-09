# Apple Network Extension (Packet Tunnel)

**Status: not done.** Do **not** claim App Store VPN entitlement is complete,
approved, or production-ready. This repo keeps an **NE scaffold** that applies
tunnel settings then **fails closed** — no fake production Packet Tunnel.

## Hard blockers (cannot finish without Apple / Mac)

1. **Paid Apple Developer Program** membership
2. **Network Extension → Packet Tunnel** capability on App ID + extension App ID
3. Provisioning profiles for Runner **and** extension
4. Xcode Network Extension target (sources under `PacketTunnelStub/` are not wired into the Runner project yet)
5. ABI-thinned engine binary **inside** the extension process
6. macOS machine with Xcode to archive / upload IPA or TestFlight

## What exists in-repo (no paid account required)

- Flutter MethodChannel stub (`ios/Runner/VpnMethodChannel.swift`) — `requestVpnPermission` → `false`, `startTunnel` → `ne_not_wired`
- [`ios/PacketTunnelStub/PacketTunnelProvider.swift`](../ios/PacketTunnelStub/PacketTunnelProvider.swift) — builds `NEPacketTunnelNetworkSettings` (IPv4 `10.7.0.2`, intentional `10.7.0.0/24`, DNS) then refuses connected without engine/entitlement
- Example entitlements: `AndVpnPacketTunnel.entitlements.example`, `Runner.entitlements.example`
- Extension [`Info.plist.example`](../ios/PacketTunnelStub/Info.plist.example) (`NSExtension` Packet Tunnel keys)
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
3. **App Group (recommended)**
   - Shared container for config / engine assets between Runner and extension
     (e.g. `group.com.andgroupco.andvpn`).
4. **Provisioning**
   - Development + Distribution profiles for **both** App IDs that include the
     Network Extension entitlement and App Group.
5. **Xcode signing**
   - Runner + extension targets use those profiles.
   - Entitlement keys (see `*.entitlements.example`):
     - `com.apple.developer.networking.networkextension` = `packet-tunnel-provider`
     - `com.apple.security.application-groups` when sharing files
6. **User consent**
   - Load/save `NETunnelProviderManager`; start the tunnel only after the system
     VPN permission UI succeeds.
7. **Engine inside the extension**
   - ABI-thinned binary in the extension process only — see [`ENGINE_DROP.md`](ENGINE_DROP.md).

Apple may require additional review for VPN apps; entitlement presence ≠ App
Store approval.

## Wire-up notes (Mac + Xcode)

1. Create Packet Tunnel extension target; copy `PacketTunnelStub/PacketTunnelProvider.swift`.
2. Merge keys from `PacketTunnelStub/Info.plist.example` into the extension Info.plist.
3. Apply example entitlements; enable App Group if sharing configs with Runner.
4. Set `NETunnelProviderProtocol.providerBundleIdentifier` to the extension id.
5. Flip MethodChannel `requestVpnPermission` / `startTunnel` to load/save managers and start the session.
6. Do **not** report `connected` from the Flutter stub until the extension
   actually brings up `NEPacketTunnelNetworkSettings` **and** an engine owns packets.

Until then, Flutter reports “not wired”. Desktop Mac OpenVPN-bundle work is
separate and does not unblock this mobile entitlement track.

## Exact next human steps (Enoch)

See [`IOS_XCODE_SETUP.md`](IOS_XCODE_SETUP.md) and
[`DISTRIBUTION.md`](DISTRIBUTION.md#ios--next-human-steps-mac--apple-account).
