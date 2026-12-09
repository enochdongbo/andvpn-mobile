# Platform channel contract

Channel name: `com.andgroupco.andvpn/vpn`

| Method | Android | iOS |
|---|---|---|
| `requestVpnPermission` | `VpnService.prepare` → system VPN consent | Stub returns `false` until NE manager is wired |
| `startTunnel` | Starts `AndVpnTunnelService`, waits for TUN (+ engine if dropped) | Error `ne_not_wired` |
| `stopTunnel` | Stops tunnel service / engine / closes TUN | No-op disconnected |
| `tunnelStatus` | `{ state, message, mode }` from service | Stub disconnected |
| `getDataDir` | `context.filesDir` | Application Support `/AndVPN` |
| `getTrafficStats` | `{ rxBytes, txBytes, rxRateBps, txRateBps, available }` — zeros + `available:false` until packet loop | Same stub zeros |
| `openExternal` | `ACTION_VIEW` https URL (updates / privacy) | `UIApplication.open` |

`startTunnel` args (map):

```json
{ "protocol": "V2RAY", "config": "...", "endpoint": "host", "port": 443 }
```

Success map includes `mode`: `stub` (no binary) or `engine` (process ready).

Flutter Home → `VpnService.connect` / `disconnect` → engine → this channel.

## Stub vs real (honest)

| Piece | Android | iOS |
|---|---|---|
| VPN permission dialog | **Real** (`VpnService.prepare`) | Stub (`false`) |
| TUN / interface up | **Real** (`Builder.establish`) | Not wired |
| Engine process | **When binary dropped** (ready marker + `protect`) | Stub |
| Default route `0.0.0.0/0` | **Not added** (avoids black-hole) | — |
| Packet loop TUN ↔ engine | **Not yet** | Stub |
| Session API + heartbeat | Dart (real HTTP) | Dart (real HTTP) |

Engines selected in Dart (`VpnService.engineFor`) hand config to native; drop path
is [`ENGINE_DROP.md`](ENGINE_DROP.md).

**Do not claim production VPN** until an engine reads/writes the TUN and routes
are intentional (default route only with a working packet loop).
