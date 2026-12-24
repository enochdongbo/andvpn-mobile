#!/usr/bin/env bash
# Installs the debug app on the running emulator, opens it and fails if it
# crashes. Usage: check-app-starts.sh <apk> <screenshot.png>
set -euo pipefail
id=com.andgroupco.andvpn_mobile.test
adb install -r "$1"
adb logcat -c
adb shell am start -W -n "$id/com.andgroupco.andvpn_mobile.MainActivity"
sleep 30
adb exec-out screencap -p > "$2"
if adb logcat -d | grep -A25 -E "FATAL EXCEPTION|Fatal signal|E flutter"; then
  echo "The app reported an error." >&2
  exit 1
fi
adb shell pidof "$id" || adb shell ps | grep "$id"
