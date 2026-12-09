#!/usr/bin/env bash
# Fail if large / tracked engine binaries would ship in git.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

bad=0
while IFS= read -r f; do
  case "$f" in
    *.so|*.dylib|*.dll) echo "tracked engine binary: $f"; bad=1 ;;
  esac
done < <(git ls-files)

# jniLibs should only keep .gitkeep placeholders
while IFS= read -r f; do
  base="$(basename "$f")"
  if [[ "$base" != ".gitkeep" ]]; then
    echo "unexpected jniLibs tracked file: $f"
    bad=1
  fi
done < <(git ls-files 'android/app/src/main/jniLibs/**' 2>/dev/null || true)

if [[ "$bad" -ne 0 ]]; then
  echo "Engine binaries must not be committed — see docs/ENGINE_DROP.md"
  exit 1
fi
echo "OK: no tracked engine binaries"
