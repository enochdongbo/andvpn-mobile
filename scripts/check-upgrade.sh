#!/usr/bin/env bash
# On a running emulator with root (not a Play Store image): installs the released
# 0.2.10, gives it a profile through its own link handler, installs the new
# package over it and checks the profile is still there and on screen.
# Usage: check-upgrade.sh <new.apk>
set -euo pipefail
old=https://github.com/enochdongbo/andvpn-mobile/releases/download/v0.2.10/app-x86_64-release.apk
app=com.andgroupco.andvpn_mobile
saved=/data/data/$app/files/profiles.json
work="${RUNNER_TEMP:-/tmp}"
curl -sSfL --retry 3 -o "$work/andvpn-0.2.10.apk" "$old"
adb install "$work/andvpn-0.2.10.apk"
adb root >/dev/null
adb wait-for-device

link="andvpn://$(printf '%s' '{"version":1,"deviceId":"upgrade-test","deviceName":"UpgradeTest","ipAddress":"10.0.0.9","activeProtocol":"V2RAY","protocols":[{"protocol":"V2RAY","displayName":"V2Ray","config":"{}","transport":"tcp","port":443,"endpoint":"example.test"}]}' |
  base64 | tr -d '\n=' | tr '+/' '-_')"
adb shell am start -W -a android.intent.action.VIEW -d "$link" "$app" >/dev/null
for _ in $(seq 30); do
  adb shell cat "$saved" 2>/dev/null | grep -q UpgradeTest && break
  sleep 2
done
adb shell cat "$saved" | grep -q UpgradeTest ||
  { echo "0.2.10 did not save the test profile." >&2; exit 1; }
echo "0.2.10 saved the profile."

adb shell am force-stop "$app"
adb install -r "$1"
adb shell dumpsys package "$app" | grep -E "versionCode|versionName"
adb logcat -c
adb shell monkey -p "$app" -c android.intent.category.LAUNCHER 1 >/dev/null
sleep 20
adb shell pidof "$app" >/dev/null || { echo "The new version stopped after opening." >&2; exit 1; }
if adb logcat -d | grep -E "FATAL EXCEPTION|E/flutter"; then exit 1; fi
adb shell cat "$saved" | grep -q UpgradeTest ||
  { echo "The profile was lost in the update." >&2; exit 1; }
adb shell uiautomator dump /sdcard/screen.xml >/dev/null
adb shell cat /sdcard/screen.xml | grep -q UpgradeTest ||
  { echo "The profile is saved but not shown by the new version." >&2; exit 1; }
echo "The profile survived the update and is on screen."
