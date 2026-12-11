# Platform channel contract

Channel name: `com.andgroupco.andvpn/vpn`

| Method | Android | iOS |
|---|---|---|
| `requestVpnPermission` | `VpnService.prepare` → system VPN consent | Saves/reloads `NETunnelProviderManager`; entitlement required |
| `startTunnel` | Requires an engine, then starts `AndVpnTunnelService`; missing engine fails before TUN | Starts Packet Tunnel and waits for OS state; provider fails closed without an engine |
| `stopTunnel` | Stops tunnel service / engine / closes TUN | Stops the Packet Tunnel manager connection |
| `tunnelStatus` | `{ state, message, mode }` from service | Reads Packet Tunnel connection state |
| `getDataDir` | `context.filesDir` | Application Support `/AndVPN` |
| `getTrafficStats` | `{ rxBytes, txBytes, rxRateBps, txRateBps, available }` — unavailable until engine-owned counters are wired | Same stub zeros |
| `openExternal` | `ACTION_VIEW` https URL (updates / privacy) | `UIApplication.open` |

`startTunnel` args (map):

```json
{ "protocol": "V2RAY", "config": "...", "endpoint": "host", "port": 443 }
```

Success map includes `mode: engine` (process ready). Missing-engine responses fail before TUN setup.

Flutter Home → `VpnService.connect` / `disconnect` → engine → this channel.

## File picker channel

Channel name: `com.andgroupco.andvpn/files`

`pickGeoAssetFile` opens the native document picker for a `.dat` file, copies it
to temporary app-readable storage, and returns its path and original filename.
The Dart Geo asset manager accepts `geoip.dat`, `geosite.dat`, and V2Fly's
`dlc.dat` name, then stages validated files under app-private
`geo-assets/` (50 MiB maximum per file). Staged files are not currently passed
to either mobile tunnel engine.

## Stub vs real (honest)

| Piece | Android (current) | iOS |
|---|---|---|
| VPN permission dialog | **Real** (`VpnService.prepare`) | System NE consent on first start; entitlement required |
| TUN / interface up | **Real only with engine** (`Builder.establish`); fails closed otherwise | Provider target wired; fails before applying settings without an engine |
| Engine process | **When binary dropped** (`ANDVPN_TUN_FD`) | Missing; must run inside NE |
| Default route `0.0.0.0/0` | **Gated** (Enforce routes + engine mode) | No routes applied until an engine owns packets |
| Packet loop / traffic | Unavailable until engine-owned counters are wired; a second TUN reader would consume packets | Stub zeros (`available: false`) |
| Session API + heartbeat | Dart (real HTTP) | Dart (real HTTP) — Connect succeeds only when the OS reports connected |

Engines selected in Dart (`VpnService.engineFor`) hand config to native; drop path
is [`ENGINE_DROP.md`](ENGINE_DROP.md).

**Do not claim production VPN** until an engine reads/writes the TUN and routes
are intentional (default route only with a working packet loop).
