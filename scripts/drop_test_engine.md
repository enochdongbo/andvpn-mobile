# Drop a test engine (Android)

Do **not** commit the binary. Use filesDir (device) or local jniLibs (gitignored).

## 1. Tiny ready binary

Compile for the device ABI (`arm64-v8a` or `armeabi-v7a`):

```c
#include <stdio.h>
#include <unistd.h>
int main(void) {
  puts("ANDVPN_ENGINE_READY");
  fflush(stdout);
  for (;;) sleep(3600);
  return 0;
}
```

Name the output `libxray.so` (V2Ray) or `libopenvpn.so` (OpenVPN).

## 2a. Sidecar on device

```bash
adb shell mkdir -p /data/data/com.andgroupco.andvpn_mobile/files/engines/xray
adb push libxray.so \
  /data/data/com.andgroupco.andvpn_mobile/files/engines/xray/libxray.so
```

Reconnect in the app → notification should say **TUN + engine**; channel `mode=engine`.

## 2b. jniLibs before build

```text
android/app/src/main/jniLibs/arm64-v8a/libxray.so
```

`*.so` is gitignored; only `.gitkeep` is tracked.

## 3. Without a binary

Connection fails with `mode=stub` before establishing TUN: no engine process,
no tunnel, and no default route.
