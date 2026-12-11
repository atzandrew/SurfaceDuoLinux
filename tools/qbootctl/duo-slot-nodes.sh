#!/bin/bash
# SPDX-License-Identifier: MIT
# Make private device nodes in /dev/qb for the patched qbootctl. udev can drop
# and re-create /dev/sdXN and /dev/disk/by-partlabel while a partition table is
# being written, and upstream qbootctl silently skips a partition it can't see.
# Run as root on the Duo. Gone after a reboot.
set -eu
rm -rf /dev/qb
mkdir -p /dev/qb/labels
for d in sda sdb sdc sdd sde sdf sdg; do
  mknod "/dev/qb/$d" b $(tr : ' ' < "/sys/class/block/$d/dev")
  for p in /sys/class/block/"$d"[0-9]*; do
    k=$(basename "$p")
    mknod "/dev/qb/$k" b $(tr : ' ' < "$p/dev")
    n=$(sed -n 's/^PARTNAME=//p' "$p/uevent")
    if [ -n "$n" ]; then ln -s "/dev/qb/$k" "/dev/qb/labels/$n"; fi
  done
done
