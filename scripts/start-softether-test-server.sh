#!/usr/bin/env bash
# Starts a throwaway SoftEther server on localhost:5555 in a container named
# "softether", for the tests in CI. Usage: start-softether-test-server.sh 4.38|4.44
set -euo pipefail

case "$1" in
  4.38) # the version our server ran on 24 December 2026
    docker run -d --name softether --cap-add NET_ADMIN -e SPW=testadmin \
      -p 5555:5555/tcp siomiz/softethervpn:4.38
    ;;
  4.44) # the newest stable release, from SoftEther itself
    dir="$(mktemp -d)"
    chmod 755 "$dir"
    curl --fail --location --silent --show-error --retry 3 --max-time 120 \
      "https://github.com/SoftEtherVPN/SoftEtherVPN_Stable/releases/download/v4.44-9807-rtm/softether-vpnserver-v4.44-9807-rtm-2025.04.16-linux-x64-64bit.tar.gz" |
      tar -xz -C "$dir"
    make -C "$dir/vpnserver" >/dev/null
    # It is linked here, so it must run on the same system release.
    release="$(. /etc/os-release && echo "$VERSION_ID")"
    docker run -d --name softether --cap-add NET_ADMIN -p 5555:5555/tcp \
      -v "$dir/vpnserver:/usr/local/vpnserver" -w /usr/local/vpnserver \
      -e PATH=/usr/local/vpnserver:/usr/bin:/bin "ubuntu:$release" \
      sh -c './vpnserver start && sleep infinity'
    ready=""
    for _ in $(seq 1 15); do
      if timeout 15 docker exec softether vpncmd localhost /SERVER \
        /CMD ServerPasswordSet testadmin; then
        ready=yes
        break
      fi
      sleep 2
    done
    if [ -z "$ready" ]; then
      echo "The SoftEther test server did not start:" >&2
      docker logs softether >&2
      exit 1
    fi
    ;;
  *) echo "Unknown version: $1" >&2; exit 1 ;;
esac
