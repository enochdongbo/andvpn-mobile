# Packet Tunnel stub (not App Store ready)

This folder is a **drop path** for the future Network Extension target. It is
**not** wired into the Xcode project yet and does **not** claim Apple Network
Extension entitlement approval.

## When you wire it (on a Mac with Xcode)

1. Enable **Network Extension** → Packet Tunnel Provider on the App ID.
2. Create an App Extension target `AndVpnPacketTunnel` (Packet Tunnel).
3. Copy `PacketTunnelProvider.swift` into that target.
4. Apply entitlements from `AndVpnPacketTunnel.entitlements.example`.
5. Share an App Group with the Runner if engines need a shared container.
6. Point `NETunnelProviderProtocol.providerBundleIdentifier` at the extension.

Until then, Flutter `MethodChannel` `startTunnel` returns `ne_not_wired`.

See also: [`docs/APPLE_NETWORK_EXTENSION.md`](../../docs/APPLE_NETWORK_EXTENSION.md).
