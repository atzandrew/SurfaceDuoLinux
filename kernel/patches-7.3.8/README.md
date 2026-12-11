# Surface Duo 1 patches on Linux v7.3.8

Apply with `git am` on top of the `v7.3.8` tag of the stable tree. Build with
`kernel/duo1-738.config`. These patches are kernel code and are licensed
GPL-2.0, like the kernel itself (the MIT licence of this repo does not apply).

| # | Patch | Origin |
|---|---|---|
| 1 | Surface Duo panel driver | linuxduobench 0044, as is |
| 2 | DSI: re-apply source PLL parents at power-on | linuxduobench 0059, as is |
| 3 | DSI: let a panel turn off command-mode MDP burst | linuxduobench 0036, ported (0035 is upstream) |
| 4 | Duo board DT files | linuxduobench v6.19 series final state (uart13 is upstream) |
| 5 | Gemini penguin boot logo | ours |
| 6 | rpmh-regulator: no RPMh read-back by default | ours: 7.3 read-back hangs SM8150 at boot |
| 7 | qcom_smbx: linuxduobench v6.19 driver (SMB5/pm8150b) | TEMPORARY: replaces the 7.3 driver, drops upstream fixes; proper merge of 0025-0034 owed |
| 8 | DSI: hold the PHY PLL up while re-applying the parents | ours: without it the left panel has no clock on 7.3 |
| 9 | Surface Duo touchscreen driver | ours: multitouch on both screens, replaces linuxduobench's spi-hid-duo + iptsd |
| 10 | Surface Duo touchscreen: steady the reported position | ours: less jitter, taps no longer turn into drags |
| 11 | drm/msm: align GPU buffers of 64 KiB and more to 64 KiB | linuxduobench 0090, as is |
| 12 | drm/msm: align small GPU buffers too | ours: with 11 alone, GPU faults and KWin resets still happened |
| 13 | Surface Duo touchscreen: keep taps at the edge off the last pixel | ours: Plasma panel icons, above all the corner one, missed most taps |
| 14 | camss: SM8150 | linuxduobench (v6.19 tree), ported, context only |
| 15 | Sony IMX351 camera sensor driver | ours: register tables come from `tools/imx351-firmware.py`, timing is worked out from them |
| 16 | SMB1381 second charger driver | ours: idle state + monitoring, does not charge |
| 17 | Duo DT: the remaining I2C devices | ours: SMB1381, camera EEPROM, sensor power domain; chips that are not fitted removed |
