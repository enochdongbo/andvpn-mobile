#!/usr/bin/env bash
# Builds libopenconnect.so (LGPL-2.1) with its Java binding from the pinned
# OpenConnect release, using OpenConnect's own Android makefile. Linux only: that
# makefile expects the Linux NDK. Skipped when the library is already there.
set -euo pipefail

TAG="v9.21"
COMMIT="8b702bf2dbaf11302ed98629214b1df5d50a12aa"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUTPUT="$PROJECT_DIR/android/app/libs/openconnect"

case "${ANDVPN_ANDROID_ARCH:-all}" in
  arm) ARCHES="arm" ;;
  arm64) ARCHES="arm64" ;;
  amd64) ARCHES="x86_64" ;;
  all) ARCHES="arm arm64 x86_64" ;;
  *) echo "ANDVPN_ANDROID_ARCH must be all, arm, arm64 or amd64." >&2; exit 1 ;;
esac

abi() { case "$1" in arm) echo armeabi-v7a ;; arm64) echo arm64-v8a ;; *) echo "$1" ;; esac; }

missing=""
for arch in $ARCHES; do
  stamp="$OUTPUT/$(abi "$arch")/.$COMMIT"
  [ -f "$stamp" ] || missing="$missing $arch"
done
[ -n "$missing" ] || { echo "libopenconnect is up to date."; exit 0; }

if [ "$(uname -s)" != "Linux" ]; then
  echo "warning: libopenconnect is built on Linux; this app will have no OpenConnect." >&2
  exit 0
fi

SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:?Set ANDROID_HOME}}"
NDK="$(find "$SDK/ndk" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -n 1)"
WORK="$(mktemp -d)"
trap 'rm -rf -- "$WORK"' EXIT
git clone --quiet --depth 1 --branch "$TAG" https://gitlab.com/openconnect/openconnect.git "$WORK/oc"
[ "$(git -C "$WORK/oc" rev-parse HEAD)" = "$COMMIT" ] || { echo "Unexpected OpenConnect commit." >&2; exit 1; }
(cd "$WORK/oc" && ./autogen.sh >/dev/null)

# lz4 also creates its bin folder; keep that out of /usr/local.
export PREFIX="$WORK/unused"

for arch in $missing; do
  # 16 KB pages: newer phones refuse libraries built for 4 KB only.
  make -C "$WORK/oc/android" -j"$(nproc)" NDK="$NDK" ARCH="$arch" \
    EXTRA_LDFLAGS="-Wl,-z,max-page-size=16384" openconnect
  target="$OUTPUT/$(abi "$arch")"
  mkdir -p "$target"
  library="$(find "$WORK/oc/android" -path '*/out/lib/libopenconnect.so' -newer "$WORK/oc/configure" | grep "$( [ "$arch" = arm64 ] && echo aarch64 || echo "$arch")" | head -n 1)"
  cp -L "$library" "$target/libopenconnect.so"
  touch "$target/.$COMMIT"
done
