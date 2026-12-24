# SoftEther client

From [kittoku/Minimum-VPN-Client-for-SoftEther-VPN](https://github.com/kittoku/Minimum-VPN-Client-for-SoftEther-VPN),
commit `289fa2d4afb6ff4de8e597a175b75affd8fb8889`, Apache-2.0 (`LICENSE`).

Our changes:

- the server certificate must belong to the server name (it was not checked)
- the socket is protected before it connects, with a time limit
- settings come from the AndVPN profile; screens, preferences, logs and
  notifications are removed
- failures and the connected state are reported to `SoftEtherSession`
- UDP acceleration is never switched on: it asks SoftEther's public servers
