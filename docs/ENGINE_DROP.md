# Engine drop path (keep the app small)

Keep Xray **ABI-matched** binaries out of Flutter `assets/`. WireGuard and the
OpenVPN 2 backend are built and packaged per Android ABI. Never ship a fat
multi-arch blob in Flutter `assets/`.

## Status

| Piece | Status |
|---|---|
| Dart `VpnEngine` → MethodChannel | Done |
| Android WireGuard backend | Integrated — GoBackend owns the TUN; report connected only after peer handshake/receive |
| WireGuard traffic counters | Read from GoBackend peer statistics |
| Android OpenVPN 2 backend | Integrated from pinned ICS OpenVPN v0.7.64 source; profile parsing, native service status and byte counters |
| Android V2Ray/Xray service | Dedicated `:v2ray` process, TUN fd, socket protection, and lifecycle/status bridge implemented; build/device verification pending |
| Android profile support | VMess/VLESS share links over TCP, WebSocket, or gRPC; TLS and Reality supported |
| Android Xray AAR | Pinned-source Gradle build task configured; AAR not yet produced or verified in this environment |
| Xray traffic counters | Wired to Xray outbound counters; reset-on-read deltas are accumulated per session; real-AAR/device verification pending |
| Default route for V2Ray | **Gated** — Settings → Tunnel → Enforce default route |
| WireGuard routes and DNS | Taken from the WireGuard `.conf` (`AllowedIPs` / `DNS`), not `enforceRoutes` |
| Android IPsec, OpenConnect, SoftEther | Not implemented |
| iOS Packet Tunnel / NE | Scaffold + docs — **entitlement not claimed** |
| Other Xray-compatible protocols | Rejected until their profile formats and settings are implemented |
| Optional filesDir sidecar probe | `lib/vpn/engine_drop.dart` (probe only; **no download**) |
| Missing Android protocol backend | Fails without reporting a stub as connected |

## Generic Android sidecar layout

The optional sidecar path below remains for generic engine integrations. Android
V2Ray no longer uses this path:
```
android/app/src/main/jniLibs/
  armeabi-v7a/
    libxray.so
  arm64-v8a/
    libxray.so
```

Optional single-ABI sidecar:

```
<filesDir>/engines/xray/libxray.so
```

Resolve order: **filesDir sidecar → `nativeLibraryDir` (jniLibs)**.

### Generic sidecar ready contract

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

Production engines must own packet I/O on the TUN fd (or an equivalent
userspace stack). Do not read the TUN from a second thread to count bytes:
duplicated descriptors share the packet queue and a drain reader would steal
packets from the engine. Traffic counters must come from the engine.

### Default route safety

| Mode | Default route |
|---|---|
| Generic engine + `enforceRoutes=false` | Never — intentional `10.7.0.0/24` only |
| Generic engine + `enforceRoutes=true` (default) | `0.0.0.0/0` (+ IPv6 best-effort) |
| V2Ray + `enforceRoutes=false` | Never — intentional `10.7.0.0/24` only |
| V2Ray + `enforceRoutes=true` (default) | `0.0.0.0/0` (+ IPv6 best-effort) |

Legacy settings are migrated to the full-route default once; users can still
turn it off explicitly for split routing.

Without a supported backend, connection fails before creating a TUN. WireGuard
uses the routes in its profile. Both the generic sidecar and V2Ray require
`enforceRoutes` to route ordinary device traffic beyond the intentional TUN
subnet.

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
and `routingRules` (JSON list). The Android V2Ray service consumes these
settings and reads GeoIP/GeoSite data from app-private `filesDir/geo-assets`.
Missing required geodata fails startup with an import instruction.

## Reproducible Android V2Ray build

Gradle's `:app:buildLibv2ray` task (also a `preBuild` dependency) builds the
AAR from immutable AndroidLibXrayLite and Xray-core commit archives, applying
the socket-protection patches under `scripts/patches/`. It uses Go, gomobile,
curl, tar, Android SDK/NDK, a JDK, and Git Bash on Windows. Go modules use
goproxy.io as a fallback if the official Go proxy is unavailable. The generated
`android/app/libs/libv2ray.aar` is local-only; do not commit it. The default
build contains all Android ABIs, while ABI-split APK packaging should include
only the matching native libraries.

Before calling V2Ray production-ready or releasing it, complete and record:

1. Successful source/AAR and release APK builds.
2. VMess and VLESS connection, traffic routing, stop, and reconnect on a physical Android device.
3. Packaged native-library and per-ABI APK size checks.
4. Third-party notices and source availability required by the LGPL-3.0 and MPL-2.0 components.

## Wiring checklist

1. ~~WireGuard GoBackend + config parser + handshake-gated state~~
2. Verify WireGuard handshake, traffic, stop, and reconnect on a physical Android device
3. Complete the Android V2Ray build and physical-device verification, including traffic-counter accuracy
4. Implement Android IPsec, OpenConnect, and SoftEther backends or stop advertising them
5. Keep sidecar default routes gated and pass routing rules to production engines
6. Measure per-ABI package size after each engine; reject unexpected size growth
