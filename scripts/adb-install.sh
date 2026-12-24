# Sourced by the emulator scripts. Installs an APK, trying again if the copy
# stalls: adb's streamed install sometimes hangs for good on the old virtual
# phone, so the file is copied over first and each try has a time limit.
install_apk() {
  local try
  for try in 1 2 3; do
    timeout 180 adb install --no-streaming -r "$1" && return 0
    echo "Install stalled or failed (try $try); restarting the connection."
    adb kill-server || true
    timeout 60 adb wait-for-device || true
  done
  return 1
}
