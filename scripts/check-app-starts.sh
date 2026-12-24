#!/usr/bin/env bash
# Installs the debug app on the running emulator, opens it and fails if it
# crashes. Usage: check-app-starts.sh <apk> <screenshot.png>
set -euo pipefail
id=com.andgroupco.andvpn_mobile.test
. "$(dirname "$0")/adb-install.sh"
# Say what is happening, and never wait for ever.
step() { echo "== $(date -u +%H:%M:%S) $*"; }
trap 'step "failed; the device log follows"; timeout 30 adb logcat -d | tail -80' ERR
step "device"
timeout 30 adb shell df /data
step "installing $(du -h "$1" | cut -f1)"
install_apk "$1"
timeout 30 adb logcat -c
step "opening"
timeout 180 adb shell am start -W -n "$id/com.andgroupco.andvpn_mobile.MainActivity"
sleep 30
step "screenshot"
timeout 60 adb exec-out screencap -p > "$2"
if timeout 60 adb logcat -d | grep -A25 -E "FATAL EXCEPTION|Fatal signal|E flutter"; then
  echo "The app reported an error." >&2
  exit 1
fi
timeout 30 adb shell pidof "$id" || timeout 30 adb shell ps | grep "$id"
