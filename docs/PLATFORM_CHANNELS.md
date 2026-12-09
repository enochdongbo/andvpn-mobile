# Platform channel contract

Channel name: `com.andgroupco.andvpn/vpn`

| Method | Android | iOS |
|---|---|---|
| `requestVpnPermission` | `VpnService.prepare` → system VPN consent | Stub returns `false` until NE manager is wired |
| `startTunnel` | Starts `AndVpnTunnelService` foreground **skeleton** (no TUN/engine yet) | Error `ne_not_wired` |
| `stopTunnel` | Stops tunnel service | No-op disconnected |
| `tunnelStatus` | `{ state, message }` from service | Stub disconnected |
| `getDataDir` | `context.filesDir` | Application Support `/AndVPN` |

`startTunnel` args (map):

```json
{ "protocol": "V2RAY", "config": "...", "endpoint": "host", "port": 443 }
```

Engines selected in Dart (`VpnService.engineFor`) then handed to native with the
config payload once binaries land — see [`ENGINE_DROP.md`](ENGINE_DROP.md).

**Honest status:** Android has a VpnService **skeleton** + permissions. iOS has a
MethodChannel stub + Packet Tunnel source drop folder. Neither claims a
production packet tunnel.
