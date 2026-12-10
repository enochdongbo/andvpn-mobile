# Packet Tunnel provider scaffold (not production-ready)

The `AndVpnPacketTunnel` extension target is embedded in Runner and its manager
lifecycle is wired. The provider intentionally fails before applying network
settings because no packet engine is present. Apple entitlement approval and
matching profiles are also still required.

| File | Role |
|---|---|
| `PacketTunnelProvider.swift` | Fail-closed Packet Tunnel provider |
| `AndVpnPacketTunnel.entitlements` | Extension Packet Tunnel entitlement request |
| `Info.plist` | Extension point and principal class |
| `../Runner/Runner.entitlements` | Main app Packet Tunnel entitlement request |
| `*.example` | Reference templates |

## Entitlement checklist (docs only)

1. Apple Developer → enable **Network Extensions** → **Packet Tunnel** for both App IDs.
2. Create matching development/distribution profiles for Runner and extension.
3. Configure the Apple team in Xcode and confirm the active entitlements.
4. Add an App Group only if the eventual engine needs shared files/state.
5. Add an iOS-compatible packet engine to the extension before claiming connectivity.

Full steps: [`docs/APPLE_NETWORK_EXTENSION.md`](../../docs/APPLE_NETWORK_EXTENSION.md) ·
exact Mac checklist: [`docs/IOS_XCODE_SETUP.md`](../../docs/IOS_XCODE_SETUP.md) ·
distribution: [`docs/DISTRIBUTION.md`](../../docs/DISTRIBUTION.md#ios--next-human-steps-mac--apple-account).

The target and bridge are already wired. Until entitlement approval, profiles,
and an engine are in place, the provider refuses to configure routes and the
Flutter app reports the failed connection rather than a false connected state.
