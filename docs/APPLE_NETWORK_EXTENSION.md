# Apple Network Extension (Packet Tunnel)

**Status: not done.** Do **not** claim App Store VPN entitlement is complete or approved.

## What exists in-repo

- Flutter MethodChannel stub (`ios/Runner/VpnMethodChannel.swift`) — `startTunnel` → `ne_not_wired`
- Drop-path sources under [`ios/PacketTunnelStub/`](../ios/PacketTunnelStub/) (not an Xcode NE target yet)
- Example entitlements: `AndVpnPacketTunnel.entitlements.example`, `Runner.entitlements.example`

## Before shipping a real iOS tunnel

1. Apple Developer Program membership with **Network Extension** capability on the App ID.
2. App + Packet Tunnel **extension** target (separate process).
3. Entitlements: `com.apple.developer.networking.networkextension` with `packet-tunnel-provider`.
4. Provisioning profiles that include those entitlements.
5. User-facing VPN permission / connect UX via `NETunnelProviderManager`.
6. ABI-thinned engine inside the extension (see [`ENGINE_DROP.md`](ENGINE_DROP.md)).

## Wire-up notes (Mac + Xcode)

1. Create Packet Tunnel extension target; copy `PacketTunnelStub/PacketTunnelProvider.swift`.
2. Apply example entitlements; enable App Group if sharing configs with Runner.
3. Set `NETunnelProviderProtocol.providerBundleIdentifier` to the extension id.
4. Flip MethodChannel `requestVpnPermission` / `startTunnel` to load/save managers and start the session.

Until then, Flutter reports “not wired”. Desktop Mac OpenVPN-bundle work is separate and does not unblock this mobile entitlement track.
