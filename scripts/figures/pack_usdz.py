#!/usr/bin/env python3
"""Pack a USD layer and its textures into a .usdz.

A usdz is a zip with no compression in which every file's data starts on a 64 byte boundary, with the
root layer first. Apple's usdzip does the same, but it cannot write inside the Claude Code sandbox, so
the build script uses this instead and checks the result with usdchecker.

Usage: pack_usdz.py OUT.usdz ROOT.usda [FILE ...]   (files are stored under their base names)
"""
import os
import struct
import sys
import zipfile

ALIGN = 64
PAD_ID = 0x1986  # extra field id for padding, the one USD's own writer uses


def pack(out, files):
    # Two texture references can resolve to one file (the eyebrows and the hair share a normal map).
    files = list(dict.fromkeys(files))
    with open(out, "wb") as fp, zipfile.ZipFile(fp, "w", zipfile.ZIP_STORED) as z:
        for path in files:
            name = os.path.basename(path)
            info = zipfile.ZipInfo(name, date_time=(2026, 1, 1, 0, 0, 0))
            info.compress_type = zipfile.ZIP_STORED
            data_at = fp.tell() + 30 + len(name.encode()) + 4
            pad = (-data_at) % ALIGN
            info.extra = struct.pack("<HH", PAD_ID, pad) + b"\0" * pad
            with open(path, "rb") as src:
                z.writestr(info, src.read())
    # Check what was written rather than trusting the arithmetic.
    with zipfile.ZipFile(out) as z:
        with open(out, "rb") as fp:
            for info in z.infolist():
                fp.seek(info.header_offset + 26)
                n, m = struct.unpack("<HH", fp.read(4))
                start = info.header_offset + 30 + n + m
                if start % ALIGN or info.compress_type != zipfile.ZIP_STORED:
                    sys.exit(f"{info.filename} is not stored on a {ALIGN} byte boundary")


if __name__ == "__main__":
    if len(sys.argv) < 3 or not sys.argv[2].endswith((".usda", ".usdc", ".usd")):
        sys.exit(__doc__)
    pack(sys.argv[1], sys.argv[2:])
