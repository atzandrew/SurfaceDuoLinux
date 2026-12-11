# qbootctl for the Surface Duo 1

`surface-duo.patch` applies to https://github.com/linux-msm/qbootctl at
`39a6e6d` (GPL-3.0, so the patch is too). It:

- also switches `bluetooth`, `dsp` and `uefisecapp`, which upstream leaves on
  the old slot;
- gives a newly selected slot 7 tries, like stock, instead of 1;
- looks partitions up in `/dev/qb`, made by `duo-slot-nodes.sh`.

Build on the Duo, in the patched source:

    gcc -std=gnu11 -O2 -o qbootctl-duo qbootctl.c bootctrl_impl.c gpt-utils.c crc32.c ufs-bsg.c -I.

Used once, on 2026-12-11, to make slot A active: `-s a`, then `-m a` to mark it
as working.

**Never run `-s b`.** On copies of our tables, switching back from A to B left
the partition type GUIDs on the wrong slot. To undo a switch, write the saved
partition tables back (`docs/partitions.md`).

Writing slot state can brick a Duo for good. Save the tables and rehearse on
copies first. Attached copies take over `/dev/disk/by-partlabel`, so don't use
those links while the copies are attached.
