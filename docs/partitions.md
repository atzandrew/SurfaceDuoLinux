# Surface Duo 1 — partition layout and Linux storage strategy

Surveyed 2026-12-10 from stock Android 12 (2022.902.48), bootloader
unlocked, slot B active.

Since then (2026-12-10/11): userdata was shrunk to 16 GiB, Arch lives on
`linux` (sda7), and slot A is active with Linux in `boot_a`. See
"Persistent boot" below.

## UFS LUNs and partition map

The Duo 1 uses UFS with multiple LUNs (sda-sdg), each with their own
GPT. Key partitions:

| Partition | Block device | LUN | Contents | Notes |
|---|---|---|---|---|
| ssd | sda1 | sda | SSD? | |
| persist | sda2 | sda | Factory calibration, Wi-Fi/BT MAC, sensor data | READ ONLY — never write |
| metadata | sda3 | sda | Android metadata | ext4, r/w |
| frp | sda4 | sda | Factory reset protection | |
| misc | sda5 | sda | Bootloader message (slot switch, recovery) | |
| **userdata** | **sda6** | **sda** | **Android /data — 102 GB (92 GB free)** | ext4, encrypted |
| xbl_a/b | sdb1/sdc1 | sdb/sdc | Primary bootloader | |
| ddr | sdd2 | sdd | DDR training data | |
| abl_a/b | sde6/sde23 | sde | Android Boot Loader | |
| boot_a/b | sde9/sde26 | sde | Kernel + ramdisk | **READ-ONLY from fastboot** |
| dtbo_a/b | sde15/sde32 | sde | Device tree overlay | READ-ONLY from fastboot |
| vbmeta_a/b | sde14/sde31 | sde | Verified boot metadata | READ-ONLY from fastboot |
| modem_a/b | sde4/sde21 | sde | Modem firmware | Mounted as vfat by stock |
| dsp_a/b | sde7/sde24 | sde | DSP firmware | ext4, ro |
| bluetooth_a/b | sde5/sde22 | sde | BT firmware | vfat, ro |
| uefivarstore | sde37 | sde | UEFI variable store | For WOA UEFI |
| **super** | **sdg1** | **sdg** | **Dynamic partitions (system, vendor, product, odm)** | |

### Super (dynamic) partition contents

Inside `super` via device-mapper:
- / (system): 1.1 GB, ext4, ro
- /system_ext: 512 MB, ext4, ro
- /product: 3.6 GB, ext4, ro
- /vendor: 678 MB, ext4, ro
- /odm: 1 MB, ext4, ro
- Total: ~5.9 GB used

### Critical bootloader facts (from linuxduobench)

1. `fastboot flash` to boot_a/b, vbmeta_a/b, dtbo_a/b **FAILS** —
   "Device Error". That UFS LUN (sde) is read-only to the bootloader.
   Only a running Linux (or Android with root) can write those.

2. `fastboot boot <img>` works **ONLY after `fastboot --set-active=a`**
   in the same session. Slot B rejects it. The slot change doesn't
   persist across reboots.
   Choosing Recovery Mode in the menu restarts the phone, so it loses the
   selection too.

3. **NEVER `fastboot flashing lock`** on a modified device. No public
   EDL firehose exists — a locked modified Duo is bricked permanently.

4. Ramdisk size limit: ~40 MB. Kernel under ~60 MB decompressed.

## Storage strategies used by other projects

### linuxduobench: userdata partition (no GPT changes)
- Installed Debian onto the existing `userdata` partition (sda6).
- Did NOT modify the GPT or create new partitions.
- Android data wiped; Linux rootfs put directly on the same ext4.
- Simplest approach, but you lose Android entirely.

### OpenDuo1: shrink userdata, add a "linux" partition
- Shrunk Android userdata from 102 GB to 28 GB.
- Created a new `linux` partition (~76 GB) in the freed space.
- Requires GPT modification on sda (the userdata LUN).
- Android still works in reduced space.
- Used fastbootd (userspace fastboot in recovery) for the resize.

### Droidian: use the "win" partition
- The WOA-Project UEFI creates a "win" partition (for Windows).
- Droidian installs onto that partition.
- Requires the WOA UEFI to be installed first.

## Recommended approach for us

**Option A: Dedicated Linux partition (safest dual-boot)**
1. Boot into fastbootd (recovery mode userspace fastboot).
2. Resize userdata (shrink it).
3. Create a new `linux` partition in the freed space on sda.
4. Format as ext4, install Arch ARM rootfs there.
5. Android stays on the smaller userdata.

**Option B: Take over userdata entirely**
1. Wipe userdata.
2. Format as ext4 (without Android encryption).
3. Install Arch ARM rootfs directly.
4. Simplest, but no Android fallback.

**Option C: RAM boot only (development phase)**
1. `fastboot --set-active=a && fastboot boot <img>`
2. No writes at all. Phone unchanged on power off.
3. Limited by ramdisk size (~40 MB) and no persistent storage.

We used Option C for bring-up, then Option A.

## Persistent boot (working since 2026-12-11)

Pressing power starts Arch from the phone, with no cable.

| | Slot A (active) | Slot B |
|---|---|---|
| boot | our Linux image | stock Android 12 |
| vbmeta | flags 3, verification off | flags 0, verification on |
| Everything else in sde, plus xbl | same contents as B | same contents as A |

How it was done:

1. RAM-booted TWRP (`fastboot --set-active=a`, then `fastboot boot`).
2. Wrote the Linux image to `boot_a` with `dd` and read it back. The stock AVB
   footer stays at the end of the partition.
3. Started it from storage without changing the saved slot:
   `fastboot --set-active=a`, then `fastboot continue`.
4. Made slot A active from Arch with the patched tool in `tools/qbootctl/`,
   after rehearsing on copies of the partition tables.
5. Zeroed the first 32 bytes of `misc`, which held `bootonce-bootloader`. ABL
   doesn't clear it, so it sends every start to fastboot. It came back after
   `adb reboot bootloader` from TWRP.

### New kernels

Test over USB first with `tools/test-boot.sh`, then write the image to `boot_a`
and read it back.

### Recovery

- Volume down + power opens fastboot. From there, RAM-boot TWRP.
- `boot_a` no longer contains Android recovery or fastbootd. Recovery Mode
  bounced back to fastboot from slot B; the cause is unknown.
- Undo the switch by writing back the saved head and tail of sde and sdg, not
  with `qbootctl -s b`.
- Before the switch, the UFS boot LUN already pointed at A while the sde flags
  said B. It was the same in the 2026-12-10 backup; we don't know why.

### Risk

linuxduobench's Duo was bricked after boot partition and slot changes. Its
fastboot still opened but refused every image, RAM boots included, and the
cause isn't known. So fastboot opening is no guarantee of a way back. No public
EDL firehose loader exists for this phone.
