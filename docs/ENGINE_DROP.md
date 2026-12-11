# Engine drop path (keep the app small)

Keep Xray / OpenVPN **ABI-matched** binaries out of Flutter `assets/`; the
Android WireGuard Go backend is a Gradle dependency and is packaged per ABI.
Never ship a fat multi-arch blob in Flutter `assets/`.

## Status

| Piece | Status |
|---|---|
| Dart `VpnEngine` → MethodChannel | Done |
| Android WireGuard backend | Integrated — GoBackend owns the TUN; report connected only after peer handshake/receive |
| WireGuard traffic counters | Read from GoBackend peer statistics |
| Android Xray/OpenVPN engine **process** when binary present | Ready marker + `protect()` + `--tun-fd` / `ANDVPN_TUN_FD` |
| Xray/OpenVPN binaries | Not bundled; a device handshake has not yet been verified |
| Packet loop counters | Not used alongside engine-owned traffic; other engines need their own stats |
| Default route for Xray/OpenVPN sidecars | **Gated** — Settings → Tunnel → Enforce default route + engine mode |
| WireGuard routes and DNS | Taken from the WireGuard `.conf` (`AllowedIPs` / `DNS`), not `enforceRoutes` |
| Android IPsec, OpenConnect, SoftEther | Not implemented |
| iOS Packet Tunnel / NE | Scaffold + docs — **entitlement not claimed** |
| Bundled production `libxray` / OpenVPN | **Not in this repo** (drop locally / CI artifact) |
| Optional filesDir sidecar probe | `lib/vpn/engine_drop.dart` (probe only; **no download**) |
| Missing Android protocol backend | Fails without reporting a stub as connected |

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

Production engines must own packet I/O on the TUN fd (or an equivalent
userspace stack). Do not read the TUN from a second thread to count bytes:
duplicated descriptors share the packet queue and a drain reader would steal
packets from the engine. Traffic counters must come from the engine.

### Default route safety

| Mode | Default route |
|---|---|
| Engine + `enforceRoutes=false` (default) | Never — intentional `10.7.0.0/24` only |
| Engine + `enforceRoutes=true` | `0.0.0.0/0` (+ IPv6 best-effort) |

Without a supported backend, connection fails before creating a TUN. WireGuard
uses the routes in its profile; the sidecar engines require `enforceRoutes` to
route traffic beyond the intentional TUN subnet.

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

1. ~~WireGuard GoBackend + config parser + handshake-gated state~~
2. Verify WireGuard handshake, traffic, stop, and reconnect on a physical Android device
3. Add production Xray and OpenVPN engines with engine-owned traffic counters
4. Implement Android IPsec, OpenConnect, and SoftEther backends or stop advertising them
5. Keep sidecar default routes gated and pass routing rules to production engines
6. Measure per-ABI package size after each engine; reject unexpected size growth
