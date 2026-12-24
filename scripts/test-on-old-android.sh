#!/usr/bin/env bash
# On the running emulator: opens the app, then runs the engine tests
# (OldPhoneTest). Usage: test-on-old-android.sh <app.apk> <tests.apk> <shot.png>
#
# Both are installed with plain adb. Gradle's own installer stalled on this
# 80 MB app on the Android 7 emulator and gave up before any test ran.
set -euo pipefail
here="$(dirname "$0")"
"$here/check-app-starts.sh" "$1" "$4"
# Tests only run against an app signed with the same key, so use the pair that
# one Gradle build made.
adb uninstall com.andgroupco.andvpn_mobile.test
timeout 420 adb install "$2"
timeout 420 adb install -r "$3"
runner="$(timeout 60 adb shell pm list instrumentation | tr -d '\r' |
  sed -n 's/^instrumentation:\([^ ]*andvpn[^ ]*\) .*/\1/p' | head -n 1)"
[ -n "$runner" ] || { echo "The tests are not installed." >&2; exit 1; }
result="$(timeout 600 adb shell am instrument -w "$runner" | tr -d '\r')"
echo "$result"
# am exits 0 even when tests fail, so read what it says.
grep -qE '^OK \([1-9][0-9]* tests?\)' <<<"$result"
