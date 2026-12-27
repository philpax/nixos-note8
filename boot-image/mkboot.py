"""Wrap uniLoader in the Android boot image (header v1) that S-Boot expects in BOOT."""

import hashlib
import struct
import sys

PAGE = 2048
PARTITION = 40 * 1024 * 1024

kernel = open(sys.argv[1], "rb").read()
digest = hashlib.sha1(kernel + struct.pack("<IIII", len(kernel), 0, 0, 0)).digest()
header = struct.pack(
    "<8s10I16s512s32s1024sIQI",
    b"ANDROID!",
    len(kernel),
    0x10008000,  # kernel address
    0,  # ramdisk size
    0,  # ramdisk address
    0,  # second stage size
    0,  # second stage address
    0x10000100,  # tags address
    PAGE,
    1,  # header version
    0,  # OS version
    b"",  # name
    b"",  # command line
    digest,
    b"",  # extra command line
    0,  # recovery DTBO size
    0,  # recovery DTBO offset
    1648,  # header size
)
assert len(header) == 1648
image = header.ljust(PAGE, b"\0") + kernel
image = image.ljust((len(image) + PAGE - 1) // PAGE * PAGE, b"\0")
if len(image) > PARTITION:
    sys.exit(f"boot image is {len(image)} bytes, BOOT holds {PARTITION}")
open(sys.argv[2], "wb").write(image)
print(f"boot image: {len(image) / 1e6:.1f} MB of {PARTITION / 1e6:.1f} MB")
