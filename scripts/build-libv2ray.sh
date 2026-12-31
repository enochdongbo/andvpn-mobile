#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/andvpn-libv2ray.XXXXXX")"
LIB_DIR="$WORK_DIR/AndroidLibXrayLite"
XRAY_DIR="$WORK_DIR/Xray-core"
LIB_ARCHIVE="$WORK_DIR/AndroidLibXrayLite.tar.gz"
XRAY_ARCHIVE="$WORK_DIR/Xray-core.tar.gz"
OUTPUT="$PROJECT_DIR/android/app/libs/libv2ray.aar"

LIB_COMMIT="203f317afd7d54b4287eb17806ce0a626e73a6b7"
XRAY_COMMIT="c5edc122b70ec56e24ea8038e727da6f823e34be"
GOMOBILE_VERSION="v0.0.0-20260410095206-2cfb76559b7b"
ANDROID_ARCH="${ANDVPN_ANDROID_ARCH:-all}"

case "$ANDROID_ARCH" in
  all)
    ANDROID_TARGET="android"
    ;;
  arm|arm64|386|amd64)
    ANDROID_TARGET="android/$ANDROID_ARCH"
    ;;
  *)
    echo "ANDVPN_ANDROID_ARCH must be all, arm, arm64, 386, or amd64." >&2
    exit 1
    ;;
esac

cleanup() {
  if [ -n "$WORK_DIR" ] && [ -d "$WORK_DIR" ]; then
    rm -rf -- "$WORK_DIR"
  fi
}
trap cleanup EXIT

if ! command -v git >/dev/null 2>&1 || ! command -v go >/dev/null 2>&1 ||
  ! command -v curl >/dev/null 2>&1 || ! command -v tar >/dev/null 2>&1; then
  echo "git, Go, curl, and tar are required to build the socket-protected libv2ray AAR." >&2
  exit 1
fi
export GOPROXY="${GOPROXY:-https://goproxy.io|https://proxy.golang.org|direct}"

if [ -z "${ANDROID_HOME:-}" ] && [ -f "$PROJECT_DIR/android/local.properties" ]; then
  SDK_DIR="$(sed -n 's/^sdk.dir=//p' "$PROJECT_DIR/android/local.properties" |
    sed 's/\\\\/\\/g; s/\\:/:/g')"
  if [ -n "$SDK_DIR" ]; then
    if command -v cygpath >/dev/null 2>&1; then
      SDK_DIR="$(cygpath -m "$SDK_DIR")"
    fi
    export ANDROID_HOME="$SDK_DIR"
  fi
fi
if [ -z "${ANDROID_HOME:-}" ] && [ -z "${ANDROID_SDK_ROOT:-}" ]; then
  echo "Set ANDROID_HOME or ANDROID_SDK_ROOT before building libv2ray." >&2
  exit 1
fi
ANDROID_HOME="${ANDROID_HOME:-$ANDROID_SDK_ROOT}"
ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-$ANDROID_HOME}"
if command -v cygpath >/dev/null 2>&1; then
  ANDROID_HOME="$(cygpath -m "$ANDROID_HOME")"
  ANDROID_SDK_ROOT="$(cygpath -m "$ANDROID_SDK_ROOT")"
fi
export ANDROID_HOME ANDROID_SDK_ROOT

SDK_PATH="$ANDROID_SDK_ROOT"
if command -v cygpath >/dev/null 2>&1; then
  SDK_PATH="$(cygpath -u "$ANDROID_SDK_ROOT")"
fi
if [ -z "${ANDROID_NDK_HOME:-}" ] && [ -d "$SDK_PATH/ndk" ]; then
  NDK_PATH="$(find "$SDK_PATH/ndk" -mindepth 1 -maxdepth 1 -type d |
    sort -V | tail -n 1)"
  if [ -n "$NDK_PATH" ] && command -v cygpath >/dev/null 2>&1; then
    ANDROID_NDK_HOME="$(cygpath -m "$NDK_PATH")"
  else
    ANDROID_NDK_HOME="$NDK_PATH"
  fi
fi
if [ -z "${ANDROID_NDK_HOME:-}" ] && [ -d "$SDK_PATH/ndk-bundle" ]; then
  ANDROID_NDK_HOME="$SDK_PATH/ndk-bundle"
fi
ANDROID_NDK_HOME="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-}}"
if [ -n "${ANDROID_NDK_HOME:-}" ]; then
  if command -v cygpath >/dev/null 2>&1; then
    ANDROID_NDK_HOME="$(cygpath -m "$ANDROID_NDK_HOME")"
  fi
  export ANDROID_NDK_HOME
  ANDROID_NDK_ROOT="$ANDROID_NDK_HOME"
  export ANDROID_NDK_ROOT
fi
if [ -z "${ANDROID_NDK_HOME:-}" ]; then
  echo "Install the Android NDK or set ANDROID_NDK_HOME before building libv2ray." >&2
  exit 1
fi

if [ -n "${JAVA_HOME:-}" ]; then
  if command -v cygpath >/dev/null 2>&1; then
    JAVA_HOME="$(cygpath -m "$JAVA_HOME")"
    JAVA_BIN="$(cygpath -u "$JAVA_HOME")/bin"
  else
    JAVA_BIN="$JAVA_HOME/bin"
  fi
  export JAVA_HOME
  export PATH="$JAVA_BIN:$PATH"
fi
if ! command -v javac >/dev/null 2>&1 || ! command -v jar >/dev/null 2>&1; then
  echo "A JDK with javac and jar is required to build libv2ray." >&2
  exit 1
fi

TOOL_BIN="$WORK_DIR/bin"
mkdir -p "$TOOL_BIN"
GOBIN="$TOOL_BIN"
if command -v cygpath >/dev/null 2>&1; then
  GOBIN="$(cygpath -m "$GOBIN")"
fi
export GOBIN
go install "golang.org/x/mobile/cmd/gomobile@$GOMOBILE_VERSION"
export PATH="$TOOL_BIN:$PATH"

fetch_source_archive() {
  local repository="$1"
  local commit="$2"
  local archive="$3"
  local destination="$4"

  echo "Fetching $repository at $commit..."
  curl --fail --location --retry 3 --retry-delay 2 \
    --connect-timeout 20 --max-time 300 \
    "https://codeload.github.com/$repository/tar.gz/$commit" \
    --output "$archive"
  mkdir -p "$destination"
  tar -xzf "$archive" -C "$destination" --strip-components=1
  git -C "$destination" init --quiet
}

echo "Fetching AndroidLibXrayLite $LIB_COMMIT..."
fetch_source_archive "2dust/AndroidLibXrayLite" "$LIB_COMMIT" \
  "$LIB_ARCHIVE" "$LIB_DIR"
git -C "$LIB_DIR" apply --unidiff-zero \
  "$SCRIPT_DIR/patches/androidlibxray-socket-protector.patch"

echo "Fetching Xray-core $XRAY_COMMIT..."
fetch_source_archive "XTLS/Xray-core" "$XRAY_COMMIT" \
  "$XRAY_ARCHIVE" "$XRAY_DIR"
git -C "$XRAY_DIR" apply --unidiff-zero \
  "$SCRIPT_DIR/patches/xray-dialer-socket-protector.patch"

(
  cd "$LIB_DIR"
  XRAY_MODULE_DIR="$XRAY_DIR"
  if command -v cygpath >/dev/null 2>&1; then
    XRAY_MODULE_DIR="$(cygpath -m "$XRAY_MODULE_DIR")"
  fi
  go mod edit -replace="github.com/xtls/xray-core=$XRAY_MODULE_DIR"
  go mod tidy
  gofmt -w libv2ray_android.go
  gomobile init
  go install "golang.org/x/mobile/cmd/gobind@$GOMOBILE_VERSION"
  OUTPUT_ARG="$OUTPUT"
  if command -v cygpath >/dev/null 2>&1; then
    OUTPUT_ARG="$(cygpath -m "$OUTPUT_ARG")"
  fi
  gomobile bind -v -target "$ANDROID_TARGET" -androidapi 24 \
    -ldflags "-s -w -extldflags=-Wl,-z,max-page-size=16384" -o "$OUTPUT_ARG" .
)

echo "Built socket-protected libv2ray AAR: $OUTPUT"
