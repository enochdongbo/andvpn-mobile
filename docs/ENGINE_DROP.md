# Engine drop path (keep the app small)

Same idea as **andvpn-desktop**: ship (or sideload) **ABI-matched** Xray / OpenVPN
binaries — never a fat multi-arch blob in Flutter `assets/`.

## Status

| Piece | Status |
|---|---|
| Dart `VpnEngine` stubs | Done |
| Android `VpnService` MethodChannel skeleton | Done — **no packet tunnel yet** |
| iOS Packet Tunnel / NE | Stub + docs — **entitlement not claimed** |
| Bundled `libxray` / OpenVPN | **Not in this PR** |

## Android drop layout

```
android/app/src/main/jniLibs/
  armeabi-v7a/
    libxray.so          # or executable + libc++ as required
    libopenvpn.so
  arm64-v8a/
    libxray.so
    libopenvpn.so
```

Rules:

- Release `ndk.abiFilters` already limits to `armeabi-v7a` + `arm64-v8a`.
- Play App Bundle ABI splits must stay enabled (`bundle.abi.enableSplit`).
- Do **not** commit multi-arch zips under `assets/engines/`.
- Optional future: first-connect download of a **single ABI** sidecar into
  `filesDir/engines/<name>/` (mirror desktop app-data engines) — review size +
  signature before enabling.

## iOS drop layout

Engines run **inside** the Packet Tunnel extension process (not the UI process):

```
AndVpnPacketTunnel/          # Xcode NE target — see ios/PacketTunnelStub/
  PacketTunnelProvider.swift
  Frameworks/ or Resources/  # thinned arm64 slice only
```

Require Apple **Network Extension** entitlement before claiming App Store VPN.

## Wiring checklist (next milestones)

1. Establish real TUN (`VpnService.Builder` / `NEPacketTunnelNetworkSettings`).
2. Start ABI engine; `protect()` sockets on Android; route DNS.
3. Map Dart `connect` → native `startTunnel` success only when engine is up.
4. Measure arm64 AAB / IPA download size; reject doubles.
