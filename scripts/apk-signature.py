"""Move an APK signature between two copies of the same build.

Signing happens on the computer that holds the key. Only the signature block,
which every signed APK carries in the open, travels back:

  apk-signature.py extract signed.apk out.sig
  apk-signature.py attach unsigned.apk in.sig out.apk

`attach` fails unless the result is byte for byte the APK that was signed.
"""
import hashlib
import struct
import sys

MAGIC = b'APK Sig Block 42'


def split(apk):
    end = apk.rindex(b'PK\x05\x06')
    directory = struct.unpack('<I', apk[end + 16:end + 20])[0]
    if apk[directory - 16:directory] != MAGIC:
        sys.exit('This APK has no signature block.')
    size = struct.unpack('<Q', apk[directory - 24:directory - 16])[0]
    block = directory - size - 8
    return apk[:block], apk[block:directory], apk[directory:end], apk[end:]


def extract(signed_path, out_path):
    signed = open(signed_path, 'rb').read()
    content, block, _, _ = split(signed)
    header = f'{len(content)} {hashlib.sha256(signed).hexdigest()}\n'
    open(out_path, 'wb').write(header.encode() + block)


def attach(unsigned_path, signature_path, out_path):
    header, block = open(signature_path, 'rb').read().split(b'\n', 1)
    length, digest = header.split()
    content, _, directory, end = split(open(unsigned_path, 'rb').read())
    # The block starts on a 4096-byte boundary; zeros fill the space before it.
    length = int(length)
    if content[length:].strip(b'\0'):
        sys.exit('This is not the build that was signed.')
    content = content[:length].ljust(length, b'\0')
    end = end[:16] + struct.pack('<I', length + len(block)) + end[20:]
    apk = content + block + directory + end
    if hashlib.sha256(apk).hexdigest() != digest.decode():
        sys.exit('This is not the build that was signed.')
    open(out_path, 'wb').write(apk)


if __name__ == '__main__':
    {'extract': extract, 'attach': attach}[sys.argv[1]](*sys.argv[2:])
