#!/usr/bin/env bash
# Fails if a release APK could not reach phones as an in-app update.
# Usage: check-release-apk.sh <app.apk> <versionCode of the last release>
#        [SHA-256 of the certificate it must be signed with]
set -euo pipefail
apk="$1" last="$2" want="${3:-}"
tools="$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -n 1)"
code="$("$tools/aapt" dump badging "$apk" | sed -n "s/^package:.*versionCode='\([0-9]*\)'.*/\1/p")"
size="$(($(wc -c <"$apk")))"
echo "versionCode $code (last release $last), $size bytes"
# Android refuses to install a lower number over a higher one.
[ "$code" -gt "$last" ] || { echo "versionCode must be above $last." >&2; exit 1; }
# The updater in installed apps refuses anything larger than 100 MB.
[ "$size" -le $((100 * 1024 * 1024)) ] || { echo "Larger than 100 MB." >&2; exit 1; }
# It also refuses a package signed with a different key.
got="$("$tools/apksigner" verify --print-certs "$apk" |
  sed -n 's/.*certificate SHA-256 digest: //p' | head -n 1)"
echo "signed with certificate $got"
if [ -z "$got" ] || { [ -n "$want" ] && [ "$got" != "$want" ]; }; then
  echo "Expected certificate $want: installed apps would refuse this update." >&2
  exit 1
fi
