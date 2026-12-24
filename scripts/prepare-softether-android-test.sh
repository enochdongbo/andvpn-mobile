#!/usr/bin/env bash
# Gives the test server a certificate for "localhost", a login, and a trust
# store for SoftEtherServerTest. Usage: prepare-softether-android-test.sh <dir>
set -euo pipefail
dir="$1"
mkdir -p "$dir"
cd "$dir"
openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN=test ca" \
  -keyout ca.key -out ca.pem 2>/dev/null
openssl req -newkey rsa:2048 -nodes -subj "/CN=localhost" \
  -keyout server.key -out server.csr 2>/dev/null
printf 'subjectAltName=DNS:localhost\n' > ext
openssl x509 -req -days 2 -in server.csr -CA ca.pem -CAkey ca.key \
  -CAcreateserial -extfile ext -out server.cer 2>/dev/null
openssl rsa -traditional -in server.key -out server-rsa.key 2>/dev/null
keytool -importcert -noprompt -alias test -file ca.pem \
  -keystore trust.p12 -storetype PKCS12 -storepass testing >/dev/null 2>&1
docker cp server.cer softether:/tmp/cert.cer
docker cp server-rsa.key softether:/tmp/key.key
for _ in 1 2 3 4 5 6; do
  out="$(timeout 30 docker exec -i softether vpncmd localhost /SERVER /PASSWORD:testadmin <<'CMD' || true
ServerCertSet /LOADCERT:/tmp/cert.cer /LOADKEY:/tmp/key.key
Hub DEFAULT
UserCreate device-1 /GROUP:none /REALNAME:none /NOTE:none
UserPasswordSet device-1 /PASSWORD:right
SecureNatEnable
UserGet device-1
exit
CMD
)"
  if grep -q '|device-1' <<<"$out"; then exit 0; fi
  sleep 3
done
echo "$out" >&2
exit 1
