#!/usr/bin/env bash
# On the running emulator: installs the released 0.2.10, then the new package
# over it, as a phone does for an update. Usage: check-upgrade.sh <new.apk>
set -euo pipefail
old=https://github.com/enochdongbo/andvpn-mobile/releases/download/v0.2.10/app-x86_64-release.apk
file="${RUNNER_TEMP:-/tmp}/andvpn-0.2.10.apk"
curl -sSfL --retry 3 -o "$file" "$old"
adb install "$file"
adb install -r "$1"
adb shell dumpsys package com.andgroupco.andvpn_mobile | grep -E "versionCode|versionName"
