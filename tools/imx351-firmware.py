#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Make the register table file for our imx351 camera driver from a Surface
Duo's own vendor image.

The register values belong to Sony/Qualcomm, so neither they nor the output
belong in git. Make the file locally and copy it to the phone:

  debugfs -R "dump /lib64/camera/com.qti.sensormodule.sony_imx351.bin mod.bin" vendor.img
  python3 -I tools/imx351-firmware.py mod.bin imx351.bin
  -> /usr/lib/firmware/sony/imx351.bin

Input: a list of register writes is an array of 80-byte entries (ten u64: address,
count, id, address type, data type, operation, has-delay, id + 1, delay, id + 2),
the last one cut to 64 bytes, followed by one 16-byte slot per entry whose first
u64 is the value.

Output: "IMX351R1", then per table a be16 count and count * (be16 address, u8
value). The first table holds the common settings, the rest one mode each.
"""
import struct
import sys

MODES = [(3712, 2784), (4032, 2784), (4032, 2268), (2784, 2784), (1920, 1080)]
FPS_30_LINES = {(4032, 2268): 5048, (1920, 1080): 2092}


def tables(data):
    n = len(data) // 8
    w = struct.unpack_from("<%dQ" % n, data)

    def entry(k):
        return (k + 8 <= n and w[k] <= 0xffff and w[k + 1] == 1 and
                w[k + 3] in (1, 2) and w[k + 4] in (1, 2) and w[k + 5] <= 3 and
                w[k + 6] <= 1 and w[k + 7] == w[k + 2] + 1)

    k = 0
    while k < n:
        if not entry(k):
            k += 1
            continue
        ents = [k]
        while (ents[-1] + 20 <= n and w[ents[-1] + 9] == w[ents[-1] + 2] + 2 and
               entry(ents[-1] + 10)):
            ents.append(ents[-1] + 10)
        pool = ents[-1] + 8
        if pool + 2 * len(ents) > n:
            break
        yield [(w[e], w[pool + 2 * i]) for i, e in enumerate(ents)]
        k = pool + 2 * len(ents)


def first_wins(regs):
    """A few addresses come twice, the second time as 0; the phone uses the first."""
    out = {}
    for a, v in regs:
        if v > 0xff:
            sys.exit("value 0x%x of register 0x%04x is not a byte" % (v, a))
        out.setdefault(a, v)
    return out


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    common, modes = None, {}
    for regs in tables(open(sys.argv[1], "rb").read()):
        if len(regs) < 100:
            continue
        if regs[0][0] == 0x0101:
            common = first_wins(regs)
            continue
        r = first_wins(regs)
        g = lambda a: r[a] << 8 | r[a + 1]
        size = (g(0x034c), g(0x034e))
        if r.get(0x0220):       # HDR
            continue
        if size in FPS_30_LINES and g(0x0340) != FPS_30_LINES[size]:
            continue            # the same mode at a higher frame rate
        modes.setdefault(size, r)
    if not common:
        sys.exit("no common settings found")
    missing = [m for m in MODES if m not in modes]
    if missing:
        sys.exit("modes not found: %s" % missing)

    out = b"IMX351R1"
    for t in [common] + [modes[m] for m in MODES]:
        t = {a: v for a, v in t.items() if a != 0x0100}
        out += struct.pack(">H", len(t))
        out += b"".join(struct.pack(">HB", a, v) for a, v in t.items())
    open(sys.argv[2], "wb").write(out)
    print("%s: %d common registers, modes %s" %
          (sys.argv[2], len(common), ", ".join("%dx%d" % m for m in MODES)))


main()
