#!/bin/bash
# SPDX-License-Identifier: MIT
# Build a minimal initramfs for Surface Duo 1 RAM boot testing.
# Uses Alpine Linux minirootfs (aarch64) + dropbear SSH.
# Everything runs from RAM; nothing on the phone is written.
#
# usage: make-initramfs.sh <out.cpio.gz> [ssh-pubkey]
#   Run on an aarch64 host (Hydra) or with qemu-user for cross.
#   ssh-pubkey: path to your ed25519 public key for root login.
set -e

OUT=$1
KEY=$2
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)

[ -n "$OUT" ] || { echo "usage: make-initramfs.sh <out.cpio.gz> [ssh-pubkey]"; exit 1; }
OUT=$(realpath -m "$OUT")

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
CACHE=${CACHE_DIR:-/tmp/sd1-alpine-cache}
mkdir -p "$CACHE"

AL=https://dl-cdn.alpinelinux.org/alpine/v3.22

echo "=== downloading Alpine minirootfs ==="
cd "$CACHE"
MR=$(curl -s $AL/releases/aarch64/latest-releases.yaml | grep -o 'alpine-minirootfs-[0-9.]*-aarch64.tar.gz' | head -1)
[ -n "$MR" ] || { echo "error: could not find Alpine minirootfs release"; exit 1; }
[ -f "$MR" ] || curl -sO $AL/releases/aarch64/$MR
echo "minirootfs: $MR"

echo "=== extracting base ==="
mkdir -p "$W/root"
cd "$W/root"
tar -xzf "$CACHE/$MR"

echo "=== downloading packages ==="
# Minimal set for RAM boot testing
# The resolver below does not follow deps: list dropbear's libs explicitly.
PKGS="dropbear dropbear-scp dropbear-dbclient utmps-libs skalibs-libs
      sgdisk e2fsprogs e2fsprogs-libs libgcc libstdc++ popt libuuid libblkid libcom_err libeconf
      util-linux-misc pciutils usbutils i2c-tools evtest strace less nano htop
      iw wpa_supplicant wireless-regdb"

# Fetch APKINDEX
for r in main community; do
  curl -s $AL/$r/aarch64/APKINDEX.tar.gz | tar -xzO APKINDEX > "$CACHE/APKINDEX.$r"
done

# Simple package resolver: for each package, find its apk and download
resolve_pkg() {
  local pkg=$1
  for r in main community; do
    local ver=$(awk -v p="P:$pkg" '$0==p{f=1} f&&/^V:/{print substr($0,3); exit}' "$CACHE/APKINDEX.$r")
    if [ -n "$ver" ]; then
      local f="$pkg-$ver.apk"
      [ -f "$CACHE/$f" ] || curl -sfo "$CACHE/$f" "$AL/$r/aarch64/$f" || { echo "FAILED: $f"; return 1; }
      tar -xzf "$CACHE/$f" 2>/dev/null || true
      echo "  $r/$f"
      return 0
    fi
  done
  echo "  NOT FOUND: $pkg"
  return 1
}

for pkg in $PKGS; do
  resolve_pkg "$pkg"
done
rm -f .PKGINFO .SIGN.* .pre-* .post-* .trigger

echo "=== installing init ==="
cp "$SCRIPT_DIR/init" init
chmod +x init

echo "=== configuring ==="
echo sd1 > etc/hostname

# SSH key
if [ -n "$KEY" ] && [ -f "$KEY" ]; then
  mkdir -p root/.ssh etc/dropbear
  cp "$KEY" root/.ssh/authorized_keys
  chmod 700 root/.ssh
  chmod 600 root/.ssh/authorized_keys
  echo "ssh key installed"
fi

# Small firmware that built-in drivers ask for before the root filesystem is
# mounted (GPU, Bluetooth). Proprietary: taken from a local extraction, never git.
SD1_FW=${SD1_FW:-$HOME/Build/sd1-firmware/lib/firmware}
if [ -d "$SD1_FW/qcom" ]; then
  mkdir -p lib/firmware/qcom lib/firmware/qca
  cp "$SD1_FW"/qcom/a6* lib/firmware/qcom/
  cp "$SD1_FW"/qca/* lib/firmware/qca/ 2>/dev/null || true
  echo "early firmware: $(ls lib/firmware/qcom lib/firmware/qca | grep -c .) files from $SD1_FW"
else
  echo "no early firmware ($SD1_FW missing): GPU and Bluetooth will stay off"
fi

# Check essentials
echo "=== checking ==="
for f in usr/sbin/dropbear bin/busybox; do
  [ -e "$f" ] && echo "ok $f" || echo "MISSING $f"
done

echo "=== packing ==="
find . | cpio -o -H newc -R 0:0 2>/dev/null | gzip -9 > "$OUT"
SIZE=$(stat -c %s "$OUT")
echo "wrote $OUT ($((SIZE / 1024)) KB, $((SIZE / 1048576)) MB)"
[ $SIZE -lt $((40 * 1048576)) ] || echo "WARNING: > 40 MB, may be too large for ABL"
