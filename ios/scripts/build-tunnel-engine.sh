#!/bin/sh
# Xcode build phase: compiles the Go part of ios/TunnelEngine into libwg-go.a.
set -eu
export PATH="$PATH:/opt/homebrew/bin:/usr/local/bin:/usr/local/go/bin"

case "$PLATFORM_NAME" in
  iphoneos) DEPLOYMENT_TARGET_CLANG_FLAG_NAME="miphoneos-version-min" ;;
  iphonesimulator) DEPLOYMENT_TARGET_CLANG_FLAG_NAME="mios-simulator-version-min" ;;
  *) echo "error: the tunnel engine does not support $PLATFORM_NAME" >&2; exit 1 ;;
esac
DEPLOYMENT_TARGET_CLANG_ENV_NAME="IPHONEOS_DEPLOYMENT_TARGET"
export DEPLOYMENT_TARGET_CLANG_FLAG_NAME DEPLOYMENT_TARGET_CLANG_ENV_NAME

if ! command -v go >/dev/null 2>&1; then
  echo "error: install Go 1.26 or newer to build the tunnel engine" >&2
  exit 1
fi

# Go's iOS target is arm64 only.
exec /usr/bin/make -C "$SRCROOT/TunnelEngine/Sources/WireGuardKitGo" build \
  PLATFORM_NAME="$PLATFORM_NAME" SDKROOT="$SDKROOT" ARCHS=arm64 \
  CONFIGURATION_BUILD_DIR="$BUILT_PRODUCTS_DIR" \
  CONFIGURATION_TEMP_DIR="$CONFIGURATION_TEMP_DIR"
