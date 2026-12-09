# Engine drop path (keep the app small)

Same idea as **andvpn-desktop**: ship (or sideload) **ABI-matched** Xray / OpenVPN
binaries — never a fat multi-arch blob in Flutter `assets/`.

## Status

| Piece | Status |
|---|---|
| Dart `VpnEngine` → MethodChannel | Done |
| Android `VpnService` + **TUN establish** | Done |
| Android engine **process** when binary present | Done — ready marker + `protect()`; **no packet loop** |
| Intentional DNS + non-default routes | Done — only after engine ready |
| Default route `0.0.0.0/0` | **Not added** (avoids black-hole without packet loop) |
| iOS Packet Tunnel / NE | Stub + docs — **entitlement not claimed** |
| Bundled production `libxray` / OpenVPN | **Not in this repo** (drop locally / CI artifact) |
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

Resolve order: **filesDir sidecar → `nativeLibraryDir` (jniLibs)**.

Probe with `EngineDrop(dataDir).probe(protocol: …)` — paths only; no network fetch.

### Ready contract

`AndVpnTunnelService` starts the binary with:

```text
<binary> --protocol … --config <cache>/engine-config.txt --endpoint … --port …
```

The process must print a stdout line containing:

```text
ANDVPN_ENGINE_READY
```

Only then does the service add intentional DNS + `10.7.0.0/24` route and report
`mode=engine`. Missing marker → `failed` (no silent black-hole).

`VpnService.protect()` is applied to a UDP socket (always) and a TCP socket toward
the remote endpoint when host/port are set.

### Drop a test engine (device / emulator)

Build or copy any tiny ABI-matched executable that prints the ready marker, e.g.:

```c
#include <stdio.h>
#include <unistd.h>
int main(void) {
  puts("ANDVPN_ENGINE_READY");
  fflush(stdout);
  for (;;) sleep(3600);
  return 0;
}
```

```bash
# example: NDK clang → libxray.so, then:
adb shell mkdir -p /data/data/com.andgroupco.andvpn_mobile/files/engines/xray
adb push libxray.so /data/data/com.andgroupco.andvpn_mobile/files/engines/xray/libxray.so
# or place under android/app/src/main/jniLibs/<abi>/ before build (gitignored *.so)
```

Helper script: [`scripts/drop_test_engine.md`](../scripts/drop_test_engine.md).

Rules:

- Release `ndk.abiFilters` already limits to `armeabi-v7a` + `arm64-v8a`.
- Play App Bundle ABI splits must stay enabled (`bundle.abi.enableSplit`).
- Do **not** commit multi-arch zips under `assets/engines/` or large `*.so` files.
- CI checks that no engine binaries are tracked — see `.github/workflows/ci.yml`.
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
2. ~~Start ABI engine; `protect()` sockets; intentional routes + DNS after ready~~ — done.
3. Packet loop: TUN ↔ engine; report connected only when engine is healthy.
4. Default route (or policy routing) only with a working packet loop.
5. Measure arm64 AAB / IPA download size; reject doubles.
