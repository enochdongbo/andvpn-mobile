#!/usr/bin/env python3
"""Fail if a 64-bit native library in an APK or AAB cannot load with 16 KB pages."""
import struct
import sys
import zipfile

bad = []
with zipfile.ZipFile(sys.argv[1]) as archive:
    libs = [n for n in archive.namelist()
            if n.endswith(".so") and ("/arm64-v8a/" in n or "/x86_64/" in n)]
    for name in libs:
        data = archive.read(name)
        table = struct.unpack_from("<Q", data, 32)[0]
        size, count = struct.unpack_from("<HH", data, 54)
        aligns = [struct.unpack_from("<Q", data, table + i * size + 48)[0]
                  for i in range(count)
                  if struct.unpack_from("<I", data, table + i * size)[0] == 1]
        if min(aligns) < 16384:
            bad.append(f"{name}: {min(aligns)}")

if not libs or bad:
    sys.exit("Not ready for 16 KB pages: " + (", ".join(bad) or "no libraries found"))
print(f"{len(libs)} libraries are ready for 16 KB pages.")
