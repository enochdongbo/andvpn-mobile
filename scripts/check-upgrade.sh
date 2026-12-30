#!/usr/bin/env bash
# On a running emulator with root (not a Play Store image): installs the latest
# release, gives it a V2Ray profile through its own link handler, installs the
# new package over it, checks the profile is still there, then connects with it
# to a private V2Ray server on this computer and loads a page through it.
# Usage: check-upgrade.sh <new.apk>
set -euo pipefail
old=https://github.com/enochdongbo/andvpn-mobile/releases/latest/download/app-x86_64-release.apk
app=com.andgroupco.andvpn_mobile
saved=/data/data/$app/files/profiles.json
work="${RUNNER_TEMP:-/tmp}"
curl -sSfL --retry 3 -o "$work/andvpn-released.apk" "$old"

# A V2Ray server only this virtual phone can use. 10.0.2.2 is this computer.
id=8a1d5c2e-4b7f-4c19-9a3e-1f6b2d8c7e40
curl -sSfL --retry 3 -o "$work/xray.zip" \
  https://github.com/XTLS/Xray-core/releases/latest/download/Xray-linux-64.zip
unzip -oq "$work/xray.zip" xray -d "$work/xray"
cat >"$work/xray/server.json" <<JSON
{"log":{"loglevel":"warning","access":"$work/xray/access.log"},
 "inbounds":[{"listen":"0.0.0.0","port":10086,"protocol":"vless",
   "settings":{"clients":[{"id":"$id"}],"decryption":"none"}}],
 "outbounds":[{"protocol":"freedom"}]}
JSON
"$work/xray/xray" run -c "$work/xray/server.json" >"$work/xray/server.log" 2>&1 &
server=$!
trap 'kill $server 2>/dev/null || true' EXIT
adb install "$work/andvpn-released.apk"
adb root >/dev/null
adb wait-for-device

link="andvpn://$(printf '%s' '{"version":1,"deviceId":"upgrade-test","deviceName":"UpgradeTest","ipAddress":"10.0.0.9","activeProtocol":"V2RAY","protocols":[{"protocol":"V2RAY","displayName":"V2Ray","config":"vless://'"$id"'@10.0.2.2:10086?type=tcp&security=none#test","transport":"tcp","port":10086,"endpoint":"10.0.2.2"}]}' |
  base64 | tr -d '\n=' | tr '+/' '-_')"
adb shell am start -W -a android.intent.action.VIEW -d "$link" "$app" >/dev/null
for _ in $(seq 30); do
  adb shell cat "$saved" 2>/dev/null | grep -q UpgradeTest && break
  # Releases from 0.3.5 on ask first: press Add.
  adb shell uiautomator dump /sdcard/add.xml >/dev/null 2>&1 || true
  read -r x y <<<"$(adb shell cat /sdcard/add.xml 2>/dev/null | tr '>' '\n' | grep -E '(text|content-desc)="Add"' | head -n 1 |
    sed -E 's/.*bounds="\[([0-9]+),([0-9]+)\]\[([0-9]+),([0-9]+)\]".*/\1 \2 \3 \4/' |
    awk 'NF==4{print int(($1+$3)/2), int(($2+$4)/2)}')"
  [ -z "${x:-}" ] || adb shell input tap "$x" "$y"
  sleep 2
done
adb shell cat "$saved" | grep -q UpgradeTest ||
  { echo "The released app did not save the test profile." >&2; exit 1; }
echo "The released app saved the profile."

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
screen() { adb shell uiautomator dump /sdcard/screen.xml >/dev/null && adb shell cat /sdcard/screen.xml; }
# Says what was on screen, for whoever reads a failure.
show_screen() {
  screen | grep -oE '(text|content-desc)="[^"]+"' || true
  adb exec-out screencap -p >upgrade.png || true
}
shown=
for _ in $(seq 6); do
  if screen | grep -q UpgradeTest; then shown=1; break; fi
  # A short screen keeps the card with the name below the fold.
  adb shell input swipe 500 1500 500 500 300
  sleep 3
done
[ -n "$shown" ] || { show_screen; echo "The profile is saved but not shown by the new version." >&2; exit 1; }
echo "The profile survived the update and is on screen."
adb shell input swipe 500 500 500 1800 300
sleep 3

# Allow the VPN ahead of time, as the person did when they first connected.
adb shell appops set "$app" ACTIVATE_VPN allow
read -r x y <<<"$(screen | tr '>' '\n' | grep -E '(text|content-desc)="Connect"' | head -n 1 |
  sed -E 's/.*bounds="\[([0-9]+),([0-9]+)\]\[([0-9]+),([0-9]+)\]".*/\1 \2 \3 \4/' |
  awk '{print int(($1+$3)/2), int(($2+$4)/2)}')"
[ -n "${x:-}" ] || { show_screen; echo "No Connect button on screen." >&2; exit 1; }
adb shell input tap "$x" "$y"
connected=
for _ in $(seq 20); do
  sleep 3
  if screen | grep -q "Connected with V2Ray"; then connected=1; break; fi
done
[ -n "$connected" ] || { show_screen; adb logcat -d | grep -iE "andvpn|xray|v2ray" | tail -40; echo "V2Ray did not connect." >&2; exit 1; }

answer="$(adb shell "printf 'GET / HTTP/1.1\r\nHost: example.com\r\nConnection: close\r\n\r\n' | nc -w 15 example.com 80" || true)"
grep -q "^HTTP/1.1 200" <<<"$answer" || { echo "No page through the VPN." >&2; exit 1; }
grep -q "accepted tcp:example.com:80" "$work/xray/access.log" ||
  { echo "The page did not go through the V2Ray server." >&2; cat "$work/xray/access.log"; exit 1; }
echo "V2Ray connected after the update and carried a page."

# A link from outside must ask: nothing is saved on Cancel, and Add saves it.
tap() {
  local x y
  read -r x y <<<"$(screen | tr '>' '\n' | grep -E '(text|content-desc)="'"$1"'"' | head -n 1 |
    sed -E 's/.*bounds="\[([0-9]+),([0-9]+)\]\[([0-9]+),([0-9]+)\]".*/\1 \2 \3 \4/' |
    awk 'NF==4{print int(($1+$3)/2), int(($2+$4)/2)}')"
  [ -n "${x:-}" ] || { show_screen; echo "No $1 button on screen." >&2; exit 1; }
  adb shell input tap "$x" "$y"
  sleep 3
}
second="andvpn://$(printf '%s' '{"version":1,"deviceId":"asked-test","deviceName":"AskedTest","ipAddress":"10.0.0.8","activeProtocol":"V2RAY","protocols":[{"protocol":"V2RAY","displayName":"V2Ray","config":"vless://'"$id"'@10.0.2.2:10086?type=tcp&security=none#two","transport":"tcp","port":10086,"endpoint":"10.0.2.2"}]}' |
  base64 | tr -d '\n=' | tr '+/' '-_')"
for answer in Cancel Add; do
  adb shell am start -W -a android.intent.action.VIEW -d "$second" "$app" >/dev/null
  asked=
  for _ in $(seq 10); do
    sleep 3
    if screen | grep -q "Add this profile?"; then asked=1; break; fi
  done
  [ -n "$asked" ] || {
    show_screen
    adb shell dumpsys activity activities | grep -E "Hist |mResumedActivity|topResumedActivity" || true
    echo "No question on screen for a link from outside." >&2
    exit 1
  }
  # The link goes to the running app, not to a second copy of it.
  copies="$(adb shell dumpsys activity activities | grep -cE "Hist +#.*$app/\.MainActivity" || true)"
  [ "$copies" -le 1 ] || { echo "$copies copies of the app are open." >&2; exit 1; }
  if adb shell cat "$saved" | grep -q AskedTest; then echo "Saved before the answer." >&2; exit 1; fi
  tap "$answer"
  if [ "$answer" = Cancel ]; then
    if adb shell cat "$saved" | grep -q AskedTest; then echo "Saved although cancelled." >&2; exit 1; fi
  else
    adb shell cat "$saved" | grep -q AskedTest || { echo "Add did not save the profile." >&2; exit 1; }
  fi
done
echo "A link asks first: Cancel saves nothing, Add saves."
