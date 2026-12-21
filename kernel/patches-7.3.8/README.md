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
| 18 | wcd934x: no headset detection without a jack | linuxduobench 0051, ported: the Duo has no jack, so no phantom headset |
| 19 | q6asm-dai: leave a failed prepare retryable | linuxduobench 0053, ported |
| 20 | q6core: register custom topologies with the DSP | linuxduobench 0068, ported |
| 21 | q6routing: a backend's own copp topology and calibration | linuxduobench 0069, ported |
| 22 | q6afe: a port's own topology and calibration | linuxduobench 0070, ported |
| 23 | sdm845: a link's backend format from the DT | linuxduobench 0071, ported |
| 24 | q6asm-dai: only offer 16 bit samples | ours: with 24 bit, playback was about 48 dB too quiet and capture too loud |
| 25 | wsa881x: unmute when the stream starts | ours: the speaker crackled whenever PipeWire opened it without playing |
| 26 | qcom_smbx: SMB5 register scales on PM8150B | ours: the PMI8998 scales gave a real 4.69 V float voltage, 3.9 A charge current and 1 A on USB 2.0 ports; also SMB5 status order, over-voltage bit, USB voltage, charge_behaviour |
| 27 | bq27xxx: BQ27742 cell protector in health | ours: over-voltage and protector faults, read as Microsoft's charger code reads them |
| 28 | Surface Duo battery pack manager | ours: port of the pack balancing in Microsoft's ms-chg.c (GPL-2.0), with its stock values; device tree node and a safe default for the eight PM8150L pins |
| 29 | fastrpc: message buffer from the remote heap for the sensors PD | upstream submission (Robin Snyders), unchanged: without it the sensor DSP faults at 0x1fffff000 and crashes on the first attach |
