# Engine drop path (keep the app small)

Same idea as **andvpn-desktop**: ship (or sideload) **ABI-matched** Xray / OpenVPN
binaries — never a fat multi-arch blob in Flutter `assets/`.

## Status

| Piece | Status |
|---|---|
| Dart `VpnEngine` → MethodChannel | Done |
| Android `VpnService` + **TUN establish** | Done |
| Android engine **process** when binary present | Done — ready marker + `protect()` + `--tun-fd` / `ANDVPN_TUN_FD` |
| Packet loop (TUN drain + traffic counters) | Done — `TunPacketLoop` |
| Intentional DNS + non-default routes | Done — after engine ready |
| Default route `0.0.0.0/0` | **Gated** — Settings → Tunnel → Enforce default route + engine mode |
| iOS Packet Tunnel / NE | Scaffold + docs — **entitlement not claimed** |
| Bundled production `libxray` / OpenVPN | **Not in this repo** (drop locally / CI artifact) |
| Optional filesDir sidecar probe | `lib/vpn/engine_drop.dart` (probe only; **no download**) |

## Android drop layout

```
android/app/src/main/jniLibs/
  armeabi-v7a/
    libxray.so
    libopenvpn.so
  arm64-v8a/
    libxray.so
    libopenvpn.so
```

Optional single-ABI sidecar:

```
<filesDir>/engines/xray/libxray.so
<filesDir>/engines/openvpn/libopenvpn.so
```

Resolve order: **filesDir sidecar → `nativeLibraryDir` (jniLibs)**.

### Ready contract

`AndVpnTunnelService` starts the binary with:

```text
<binary> --protocol … --config <cache>/engine-config.txt --endpoint … --port …
  [--tun-fd <n>]
```

Env: `ANDVPN_PROTOCOL`, `ANDVPN_ENDPOINT`, `ANDVPN_PORT`, optional `ANDVPN_TUN_FD`.

The process must print a stdout line containing:

```text
ANDVPN_ENGINE_READY
```

Only then does the service keep the TUN up in engine mode. Missing marker → `failed`.

Production engines should **read/write the TUN fd** (or equivalent userspace stack). The Flutter/Android drain loop counts RX and keeps the interface alive; it does **not** implement full NAT by itself.

### Default route safety

| Mode | Default route |
|---|---|
| Stub (no engine) | Never |
| Engine + `enforceRoutes=false` (default) | Never — intentional `10.7.0.0/24` only |
| Engine + `enforceRoutes=true` | `0.0.0.0/0` (+ IPv6 best-effort) |

Enabling enforce without an engine that processes packets **will black-hole** device traffic until disconnect.

### Drop a test engine

See [`scripts/drop_test_engine.md`](../scripts/drop_test_engine.md). Minimal ready-only binaries still validate process + protect + loop path; they do **not** make enforceRoutes safe.

## iOS

Engines run **inside** the Packet Tunnel extension. The target is wired under
`ios/PacketTunnelStub/`; remaining blockers are Apple Network Extension
entitlement approval, matching profiles, and a thinned iOS engine —
[`APPLE_NETWORK_EXTENSION.md`](APPLE_NETWORK_EXTENSION.md).

## Packaging (local / CI — never commit binaries)

```powershell
# Example: stage ABI libs before release APK (paths are local-only)
$abi = "arm64-v8a"
$dest = "android\app\src\main\jniLibs\$abi"
New-Item -ItemType Directory -Force -Path $dest | Out-Null
Copy-Item .\local-engines\$abi\libxray.so $dest\
# then: flutter build apk --release …
```

GitHub Actions should download engine artifacts into `jniLibs/<abi>/` in a
**release** workflow only — keep `main` CI free of binaries
(`scripts/check_no_engine_binaries.sh`).

Flutter extras on `startTunnel` now include `domainStrategy`, `manageRules`,
and `routingRules` (JSON list). Production engines should read those when
`manageRules` is true; the Android service still only establishes TUN + process.

## Wiring checklist

1. ~~Establish TUN~~
2. ~~Start ABI engine; `protect()`; intentional routes + DNS~~
3. ~~Packet loop + traffic counters~~
4. ~~Default route gated by enforceRoutes + engine~~
5. ~~Pass routing rule extras from Flutter~~
6. Production engine that owns TUN / userspace stack + consumes routingRules
7. Measure AAB / IPA size; reject doubles
