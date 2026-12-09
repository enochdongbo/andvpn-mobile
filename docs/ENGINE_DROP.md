# Engine drop path (keep the app small)

Same idea as **andvpn-desktop**: ship (or sideload) **ABI-matched** Xray / OpenVPN
binaries — never a fat multi-arch blob in Flutter `assets/`.

## Status

| Piece | Status |
|---|---|
| Dart `VpnEngine` → MethodChannel | Done |
| Android `VpnService` + **TUN establish** | Done — **engine process still stub** |
| iOS Packet Tunnel / NE | Stub + docs — **entitlement not claimed** |
| Bundled `libxray` / OpenVPN | **Not in this PR** |
| Optional filesDir sidecar probe | `lib/vpn/engine_drop.dart` (probe only; **no download**) |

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

Optional single-ABI sidecar (not auto-downloaded):

```
<filesDir>/engines/xray/libxray.so
<filesDir>/engines/openvpn/libopenvpn.so
```

Probe with `EngineDrop(dataDir).probe(protocol: …)` — paths only; no network fetch
in this milestone.

Rules:

- Release `ndk.abiFilters` already limits to `armeabi-v7a` + `arm64-v8a`.
- Play App Bundle ABI splits must stay enabled (`bundle.abi.enableSplit`).
- Do **not** commit multi-arch zips under `assets/engines/`.
- First-connect download of a **single ABI** sidecar stays optional and must pass
  size + signature review before enabling.

## iOS drop layout

Engines run **inside** the Packet Tunnel extension process (not the UI process):

```
AndVpnPacketTunnel/          # Xcode NE target — see ios/PacketTunnelStub/
  PacketTunnelProvider.swift
  Frameworks/ or Resources/  # thinned arm64 slice only
```

Require Apple **Network Extension** entitlement before claiming App Store VPN.

## Wiring checklist (remaining for production)

1. ~~Establish TUN (`VpnService.Builder`)~~ — done on Android (no default route yet).
2. Start ABI engine; `protect()` sockets on Android; add intentional routes + DNS.
3. Packet loop: TUN ↔ engine; report connected only when engine is healthy.
4. Measure arm64 AAB / IPA download size; reject doubles.
