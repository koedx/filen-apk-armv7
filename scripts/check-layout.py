#!/usr/bin/env python3
"""Fail if signing changed any entry's local zip header (outside META-INF/).

apkdelta reuses an entry from the installed APK only if its byte region is unchanged, so a signer
that re-pads entries turns a small update into a large download.
Usage: check-layout.py BEFORE.apk AFTER.apk
"""
import struct
import sys
import zipfile


def entries(path):
    out = {}
    with open(path, "rb") as f, zipfile.ZipFile(path) as z:
        for i in z.infolist():
            if i.filename.startswith("META-INF/"):
                continue
            f.seek(i.header_offset)
            head = f.read(30)
            name_len, extra_len = struct.unpack("<HH", head[26:30])
            out[i.filename] = (head + f.read(name_len + extra_len), i.CRC, i.compress_size)
    return out


before, after = entries(sys.argv[1]), entries(sys.argv[2])
changed = sorted(k for k in before.keys() | after.keys() if before.get(k) != after.get(k))
print(f"entries compared: {len(before)}; changed: {len(changed)}")
for name in changed[:10]:
    print(f"  {name}")
sys.exit(4 if changed else 0)
