# Apple Network Extension (Packet Tunnel)

**Status: not done.** Do not claim App Store VPN entitlement is complete.

Before shipping a real iOS (or Apple) tunnel:

1. Apple Developer Program membership with **Network Extension** capability enabled for the App ID.
2. App + Packet Tunnel **extension** target (separate process).
3. Entitlements: `com.apple.developer.networking.networkextension` with `packet-tunnel-provider`.
4. Provisioning profiles that include those entitlements.
5. User-facing VPN permission / connect UX via `NETunnelProviderManager`.

Until then, Flutter `MethodChannel` stubs return “not wired”. Desktop Mac OpenVPN-bundle work continues separately and does not unblock this mobile entitlement track.
