#!/usr/bin/env bash
# Run this yourself, once. It reads the Android release key from the Windows
# computer and stores it in this repository's GitHub secrets, so any push can
# sign releases. The key is never printed and no copy of it is written to disk.
#
# First, sign GitHub's tool in as the repository owner (once):
#   gh auth login          (choose the enochdongbo account)
# Usage: set-android-signing-secrets.sh [ssh-name-of-the-windows-computer]
set -euo pipefail
set +x
repo=enochdongbo/andvpn-mobile
host="${1:-hetawk-win}"
want=61763bf6b06fcd5089faa9f61fed6abf2377e7739bec3e795ee887a83bb77f9c
password="${ANDROID_KEYSTORE_PASSWORD:-android}" # Android's standard debug password
alias="${ANDROID_KEY_ALIAS:-androiddebugkey}"
file='C:\Users\HetawkObg\.android\debug.keystore'

GH_TOKEN="$(gh auth token --user "${repo%%/*}" 2>/dev/null)" ||
  { echo "Sign in first: gh auth login (choose ${repo%%/*})." >&2; exit 1; }
export GH_TOKEN

echo "Reading the key from $host..."
key="$(ssh "$host" "powershell -NoProfile -Command \"[Convert]::ToBase64String([IO.File]::ReadAllBytes('$file'))\"" | tr -d '\r\n')"
[ -n "$key" ] || { echo "Nothing was read from $host." >&2; exit 1; }

# Check it is the right key when this computer can read the file format; the
# release build checks the signature in any case.
got="$(printf '%s' "$key" | base64 -d |
  openssl pkcs12 -passin "pass:$password" -nokeys 2>/dev/null |
  openssl x509 -noout -fingerprint -sha256 2>/dev/null |
  sed 's/.*=//' | tr -d ':' | tr 'A-F' 'a-f')" || got=""
if [ -n "$got" ] && [ "$got" != "$want" ]; then
  echo "That is not the key AndVPN was released with. Nothing was changed." >&2
  exit 1
fi

printf '%s' "$key" | gh secret set ANDROID_KEYSTORE_BASE64 --repo "$repo"
printf '%s' "$password" | gh secret set ANDROID_KEYSTORE_PASSWORD --repo "$repo"
printf '%s' "$password" | gh secret set ANDROID_KEY_PASSWORD --repo "$repo"
printf '%s' "$alias" | gh secret set ANDROID_KEY_ALIAS --repo "$repo"
echo "Done. Keep an offline copy of debug.keystore (a USB stick): GitHub cannot give it back."
