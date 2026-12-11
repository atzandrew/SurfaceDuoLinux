#!/bin/bash
# SPDX-License-Identifier: MIT
# Prepare a mainline DTB for the Duo's ABL bootloader:
#   1. Rename /memory@... to /memory (ABL fills in the RAM node)
#   2. Add an overlay sink with __symbols__ for every label the board
#      dtbo references (ABL must be able to apply the overlay)
#   3. Remove any simple-framebuffer node (ABL doesn't set one up)
#
# usage: fixup-duo-dtb.sh <input.dtb> <output.dtb> [labels-file]
#   labels-file: one label per line; defaults to the linuxduobench
#   dt31-fixup-labels.txt shipped alongside this script.
set -e

IN=$1; OUT=$2
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
LABELS=${3:-$SCRIPT_DIR/dt31-fixup-labels.txt}

[ -s "$IN" ] || { echo "error: missing input DTB $IN"; exit 1; }
[ -s "$LABELS" ] || { echo "error: missing labels file $LABELS"; exit 1; }

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

dtc -q -I dtb -O dts -o "$W/base.dts" "$IN"

# rename memory@XXXXXXXX -> memory
sed -i 's/^\tmemory@[0-9a-f]* {/\tmemory {/' "$W/base.dts"
grep -q $'^\tmemory {' "$W/base.dts" || { echo "error: no top-level memory node found"; exit 1; }

python3 -I - "$W/base.dts" "$LABELS" "$W/sink.dts" <<'PY'
import re, sys
s = open(sys.argv[1]).read()
labels = open(sys.argv[2]).read().split()

# drop simple-framebuffer (ABL leaves no framebuffer for it)
s, n = re.subn(
    r'\n\t+framebuffer@[0-9a-f]+ \{\n\t+compatible = "simple-framebuffer";.*?\n\t+\};',
    '', s, flags=re.S)
if n:
    print(f"dropped {n} simple-framebuffer node(s)")

# find highest existing phandle
ph = max(int(x, 16) for x in re.findall(r'phandle = <0x([0-9a-f]+)>', s)) + 1

# build the overlay sink and __symbols__
sink = '\n\tduo-abl-overlay-sink {\n\t\tstatus = "disabled";\n'
syms = '\n\t__symbols__ {\n'
for i, label in enumerate(labels):
    sink += '\t\t%s {\n\t\t\tphandle = <0x%x>;\n\t\t};\n' % (label, ph + i)
    syms += '\t\t%s = "/duo-abl-overlay-sink/%s";\n' % (label, label)

# insert before the final };
idx = s.rindex('};')
out = s[:idx] + sink + '\t};\n' + syms + '\t};\n' + s[idx:]
open(sys.argv[3], 'w').write(out)
print(f"{len(labels)} overlay labels sunk")
PY

dtc -q -I dts -O dtb -o "$W/presink.dtb" "$W/sink.dts"

# Add qcom,msm-id and qcom,board-id properties (ABL uses these to pick the DTB).
# SM8150 v2 = 0x153 / 0x20000; board-id <0 0> = generic (linuxduobench finding).
python3 -I - "$W/presink.dtb" "$OUT" <<'PY'
import struct, subprocess, sys

dtb = open(sys.argv[1], 'rb').read()
out = sys.argv[2]

# fdtput adds properties to an existing DTB
for prop, vals in [
    ('qcom,msm-id', [0x153, 0x20000]),
    ('qcom,board-id', [0, 0]),
]:
    args = ['fdtput', '-t', 'u', sys.argv[1], '/', prop] + [str(v) for v in vals]
    subprocess.check_call(args)
    print(f"added {prop} = <{' '.join(hex(v) for v in vals)}>")

# /memory reg: base 0x80000000, size 0 (ABL fills in the size). This is what every DTB
# that has booted (6.19 v9-v13, 7.3.8 v2-v5) carries; an all-zero reg was never tested.
subprocess.check_call(['fdtput', '-t', 'x', sys.argv[1], '/memory', 'reg', '0', '80000000', '0', '0'])
print("set /memory reg to <0 0x80000000 0 0> (ABL fills in the size)")

import shutil
shutil.copy2(sys.argv[1], out)
PY

echo "wrote $OUT ($(stat -c %s "$OUT") bytes)"
