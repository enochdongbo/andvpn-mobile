# Platform channel contract

Channel name: `com.andgroupco.andvpn/vpn`

| Method | Android | iOS |
|---|---|---|
| `requestVpnPermission` | `VpnService.prepare` → system VPN consent | Stub returns `false` until NE manager is wired |
| `startTunnel` | Starts `AndVpnTunnelService`, waits for **TUN establish** | Error `ne_not_wired` |
| `stopTunnel` | Stops tunnel service / closes TUN | No-op disconnected |
| `tunnelStatus` | `{ state, message }` from service | Stub disconnected |
| `getDataDir` | `context.filesDir` | Application Support `/AndVPN` |

`startTunnel` args (map):

```json
{ "protocol": "V2RAY", "config": "...", "endpoint": "host", "port": 443 }
```

Flutter Home → `VpnService.connect` / `disconnect` → engine → this channel.

## Stub vs real (honest)

| Piece | Android | iOS |
|---|---|---|
| VPN permission dialog | **Real** (`VpnService.prepare`) | Stub (`false`) |
| TUN / interface up | **Real** (`Builder.establish`) | Not wired |
| Default route `0.0.0.0/0` | **Not added** (avoids black-hole) | — |
| Packet loop / engine process | **Stub** (config accepted, ignored) | Stub |
| Session API + heartbeat | Dart (real HTTP) | Dart (real HTTP) |

Engines selected in Dart (`VpnService.engineFor`) hand config to native; binaries
land later — see [`ENGINE_DROP.md`](ENGINE_DROP.md).

**Do not claim production VPN** until an engine reads/writes the TUN and routes
are intentional.
