#!/usr/bin/env bash
# On a running Android 12+ emulator with root: installs one test build, hands it
# a newer one, and checks that it replaced itself with no tap.
# Usage: check-self-update.sh <installed.apk> <newer.apk> <newer versionCode>
set -euo pipefail
app=com.andgroupco.andvpn_mobile.test
here="$(dirname "$0")"
. "$here/adb-install.sh"
install_apk "$1"
adb root >/dev/null
adb wait-for-device
# Open it once so that it counts as running for the person.
adb shell monkey -p "$app" -c android.intent.category.LAUNCHER 1 >/dev/null
sleep 10
# What the person allows once in Settings.
adb shell appops set "$app" REQUEST_INSTALL_PACKAGES allow
folder=/data/data/$app/cache/andvpn-updates
owner="$(adb shell stat -c %u /data/data/$app | tr -d '\r')"
adb shell mkdir -p "$folder"
adb push "$2" "$folder/next.apk" >/dev/null
adb shell chown -R "$owner:$owner" "$folder"
adb shell restorecon -R "/data/data/$app/cache"
adb shell am broadcast -n "$app/com.andgroupco.andvpn_mobile.DebugUpdateReceiver" >/dev/null
for _ in $(seq 30); do
  sleep 3
  now="$(adb shell dumpsys package "$app" | sed -n 's/.*versionCode=\([0-9]*\).*/\1/p' | head -n 1)"
  [ "$now" = "$3" ] && { echo "Updated itself to versionCode $now with no tap."; exit 0; }
done
adb logcat -d | grep -iE "SelfUpdate|PackageInstaller|INSTALL_FAILED" | tail -20
echo "Still versionCode $now." >&2
exit 1
