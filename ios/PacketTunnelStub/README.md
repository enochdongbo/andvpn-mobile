# Packet Tunnel stub (not App Store ready)

This folder is a **drop path** for the future Network Extension target. It is
**not** wired into the Xcode project yet and does **not** claim Apple Network
Extension entitlement approval. Do **not** treat this as a production NE.

## Entitlement checklist (docs only)

1. Apple Developer → App ID: enable **Network Extensions** → **Packet Tunnel**.
2. Separate App ID for the extension target.
3. App Group shared with Runner (optional but typical).
4. Provisioning profiles that include those entitlements for both targets.
5. Xcode: Packet Tunnel extension target + example entitlements applied.
6. `NETunnelProviderManager` user consent before start.

Full steps: [`docs/APPLE_NETWORK_EXTENSION.md`](../../docs/APPLE_NETWORK_EXTENSION.md).

## When you wire it (on a Mac with Xcode)

1. Enable **Network Extension** → Packet Tunnel Provider on the App ID.
2. Create an App Extension target `AndVpnPacketTunnel` (Packet Tunnel).
3. Copy `PacketTunnelProvider.swift` into that target.
4. Apply entitlements from `AndVpnPacketTunnel.entitlements.example`.
5. Share an App Group with the Runner if engines need a shared container.
6. Point `NETunnelProviderProtocol.providerBundleIdentifier` at the extension.

Until then, Flutter `MethodChannel` `startTunnel` returns `ne_not_wired`.
