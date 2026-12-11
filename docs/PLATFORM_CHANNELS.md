# Platform channel contract

Channel name: `com.andgroupco.andvpn/vpn`

| Method | Android | iOS |
|---|---|---|
| `requestVpnPermission` | `VpnService.prepare` → system VPN consent | Saves/reloads `NETunnelProviderManager`; entitlement required |
| `startTunnel` | VMess/VLESS start in isolated `V2RayTunnelService`; WireGuard/OpenVPN use their dedicated backends; unsupported engines fail closed | Starts Packet Tunnel and waits for OS state; provider fails closed without an engine |
| `stopTunnel` | Stops tunnel service / engine / closes TUN | Stops the Packet Tunnel manager connection |
| `tunnelStatus` | `{ state, message, mode }` from service | Reads Packet Tunnel connection state |
| `getDataDir` | `context.filesDir` | Application Support `/AndVPN` |
| `getTrafficStats` | `{ rxBytes, txBytes, rxRateBps, txRateBps, available }` — unavailable until engine-owned counters are wired | Same stub zeros |
| `openExternal` | `ACTION_VIEW` https URL (updates / privacy) | `UIApplication.open` |

`startTunnel` args (map):

```json
{ "protocol": "V2RAY", "config": "...", "endpoint": "host", "port": 443 }
```

Android currently accepts VMess/VLESS share links over TCP, WebSocket, and
gRPC with no transport security, TLS, or Reality. It resolves the server before
creating the TUN, then starts Xray in the `:v2ray` service process with socket
protection. Unsupported profile types fail explicitly. Success means the core
started; it does not imply the default route is enabled or that traffic routing
and counters have been verified on a device.

Flutter Home → `VpnService.connect` / `disconnect` → engine → this channel.

## Android protocol diagnostics

Native connection events use the `AndVpnProtocol` Logcat tag with
`protocol=… event=…` fields. Filter with:

```powershell
adb logcat -s AndVpnProtocol:I
```

The shared timeline records channel/service startup, backend selection, and
failures for OpenVPN, WireGuard, Xray/V2Ray, and unsupported protocols.
OpenVPN adds state transitions and safe error categories; WireGuard records
handshake progress; engine processes record readiness and classified output.
Configuration contents, credentials, and server addresses are not logged.

## File picker channel

Channel name: `com.andgroupco.andvpn/files`

`pickGeoAssetFile` opens the native document picker for a `.dat` file, copies it
to temporary app-readable storage, and returns its path and original filename.
The Dart Geo asset manager accepts `geoip.dat`, `geosite.dat`, and V2Fly's
`dlc.dat` name, then stages validated files under app-private
`geo-assets/` (50 MiB maximum per file). The Android V2Ray service passes this
directory to Xray and fails startup when an enabled rule requires a missing
`geoip.dat` or `geosite.dat`.

## Stub vs real (honest)

| Piece | Android (current) | iOS |
|---|---|---|
| VPN permission dialog | **Real** (`VpnService.prepare`) | System NE consent on first start; entitlement required |
| TUN / interface up | **Real only with engine** (`Builder.establish`); fails closed otherwise | Provider target wired; fails before applying settings without an engine |
| Engine process | Xray uses the packaged AAR in isolated `:v2ray`; generic sidecars use `ANDVPN_TUN_FD` | Missing; must run inside NE |
| Default route `0.0.0.0/0` | **Gated** (Enforce routes + engine mode) | No routes applied until an engine owns packets |
| Packet loop / traffic | Xray counters are accumulated from engine-owned reset-on-read stats; real-AAR/device verification pending | Stub zeros (`available: false`) |
| Session API + heartbeat | Dart (real HTTP) | Dart (real HTTP) — Connect succeeds only when the OS reports connected |

Engines selected in Dart (`VpnService.engineFor`) hand config to native; drop path
is [`ENGINE_DROP.md`](ENGINE_DROP.md).

**Do not claim production VPN** until an engine reads/writes the TUN and routes
are intentional (default route only with a working packet loop).
