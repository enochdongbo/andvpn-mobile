# Platform channel TODOs

Channel name: `com.andgroupco.andvpn/vpn`

| Method | Android | iOS |
|---|---|---|
| `requestVpnPermission` | `VpnService.prepare` | NE permission / manager load |
| `startTunnel` | Start VpnService + engine | Start Packet Tunnel provider |
| `stopTunnel` | Stop service | Stop tunnel |
| `tunnelStatus` | Query service | Query session status |

Engines selected in Dart (`VpnService.engineFor`) then handed to native with config payload.

**Size:** native side must load **only the ABI-matching** Xray/OpenVPN binary. Do not extract multi-arch zips into the app bundle.
