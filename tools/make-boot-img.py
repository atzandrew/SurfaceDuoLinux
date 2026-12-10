#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Build an Android boot.img (header v2) for the Surface Duo 1's ABL bootloader.

SM8150 header values from AOSP msmnile BoardConfig + linuxduobench findings.
No reference boot.img needed — values are hardcoded for the Duo.

usage: python3 -I make-boot-img.py <Image.gz> <ramdisk.cpio.gz> <dtb> <out.img> ["cmdline"]

The DTB must have:
  - qcom,msm-id = <0x153 0x20000>  (SM8150 v2)
  - qcom,board-id = <0 0>
  - /memory node (not /memory@...)
  - __symbols__ overlay sink (so ABL can apply the board dtbo)
"""
import hashlib, struct, sys, os

if len(sys.argv) < 5:
    print(__doc__)
    sys.exit(1)

kern_path, rd_path, dtb_path, out_path = sys.argv[1:5]
cmdline = sys.argv[5] if len(sys.argv) > 5 else (
    "rdinit=/init clk_ignore_unused pd_ignore_unused "
    "console=tty0 loglevel=7 panic=10 "
    "fbcon=font:TER16x32 fbcon=rotate:1 consoleblank=0"
)

# SM8150 standard values (AOSP msmnile)
PAGE = 4096
KERNEL_ADDR = 0x00008000
TAGS_ADDR = 0x00000100
SECOND_ADDR = 0x00000000
# Standard SM8150 ramdisk/dtb addresses (must match stock boot image for ABL to accept)
RAMDISK_ADDR = int(os.environ.get('RAMDISK_ADDR', '0x01000000'), 16)
DTB_ADDR = int(os.environ.get('DTB_ADDR', '0x01f00000'), 16)
# Android 11 = stock firmware on this device
OS_VERSION = (11 << 25) | (0 << 18) | (0 << 11) | (23 << 4) | 8

for path in (kern_path, rd_path, dtb_path):
    if not os.path.isfile(path) or os.path.getsize(path) == 0:
        print(f"error: missing or empty {path}")
        sys.exit(1)

K = open(kern_path, 'rb').read()
R = open(rd_path, 'rb').read()
D = open(dtb_path, 'rb').read()

print(f"kernel {len(K)} bytes ({len(K)/1048576:.1f} MB)")
print(f"ramdisk {len(R)} bytes ({len(R)/1048576:.1f} MB)")
print(f"dtb {len(D)} bytes ({len(D)/1024:.0f} KB)")
print(f"addrs: kernel {KERNEL_ADDR:#x} ramdisk {RAMDISK_ADDR:#x} "
      f"dtb {DTB_ADDR:#x} tags {TAGS_ADDR:#x}")

if len(R) >= 40 * 1048576:
    print(f"error: ramdisk {len(R)/1048576:.1f} MB >= 40 MB limit for ABL")
    sys.exit(1)

c = cmdline.encode()
if len(c) >= 512 + 1024:
    print("error: cmdline too long")
    sys.exit(1)
main_cmd, extra_cmd = c[:511], c[511:]

sha = hashlib.sha1()
for blob in (K, R, b'', b'', D):
    sha.update(blob)
    sha.update(struct.pack('<I', len(blob)))

hdr = struct.pack(
    '<8s10I16s512s32s1024sIQIIQ',
    b'ANDROID!',
    len(K), KERNEL_ADDR,
    len(R), RAMDISK_ADDR,
    0, SECOND_ADDR,
    TAGS_ADDR, PAGE,
    2,  # header version
    OS_VERSION,
    b'',  # name
    main_cmd,
    sha.digest(),
    extra_cmd,
    0,  # recovery dtbo size
    0,  # recovery dtbo offset
    1660,  # header size (v2)
    len(D), DTB_ADDR
)

def pad(data):
    r = len(data) % PAGE
    return data + b'\0' * ((PAGE - r) % PAGE)

with open(out_path, 'wb') as f:
    f.write(pad(hdr))
    f.write(pad(K))
    f.write(pad(R))
    f.write(pad(D))

total = os.path.getsize(out_path)
print(f"wrote {out_path} ({total/1048576:.1f} MB)")
