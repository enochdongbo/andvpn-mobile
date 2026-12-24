#!/usr/bin/env bash
# Fails if a release APK could not reach phones as an in-app update.
# Usage: check-release-apk.sh <app.apk> <versionCode of the last release>
set -euo pipefail
apk="$1" last="$2"
aapt="$(ls "$ANDROID_HOME"/build-tools/*/aapt | sort -V | tail -n 1)"
code="$("$aapt" dump badging "$apk" | sed -n "s/^package:.*versionCode='\([0-9]*\)'.*/\1/p")"
size="$(($(wc -c <"$apk")))"
echo "versionCode $code (last release $last), $size bytes"
# Android refuses to install a lower number over a higher one.
[ "$code" -gt "$last" ] || { echo "versionCode must be above $last." >&2; exit 1; }
# The updater in installed apps refuses anything larger than 100 MB.
[ "$size" -le $((100 * 1024 * 1024)) ] || { echo "Larger than 100 MB." >&2; exit 1; }
