# sd1 — mainline Linux on the Surface Duo 1

Arch Linux ARM on the Microsoft Surface Duo 1
(SM8150 / Snapdragon 855 / epsilon).

Mainline 7.3 stable kernel, Arch ARM rootfs.

## Status

Early bring-up. Currently working (2026-12-11): Linux 7.3.8 with the patches in
`kernel/patches-7.3.8/` (config `kernel/duo1-738.config`), starting by itself
from `boot_a` (`docs/partitions.md`): both panels, USB networking + SSH,
multitouch on both screens, charging, power key (hold 5 s to power off). Sensors (2026-12-21): accelerometer, light, proximity, compass, hinge angle
and posture through the sensor DSP (`docs/sensors.md`). linuxduobench's v6.19 kernel
(`kernel/duo1-619.config`) is the fallback. The 7.3 stable target may change. Working from the upstream SM8150 device tree
(`sm8150-microsoft-surface-duo.dts`) and linuxduobench's 6.19 patch
series as a reference for driver enablement, adapted to 7.3 stable.

## Layout

```
kernel/         defconfig, patches, build notes
rootfs/         Arch ARM rootfs build script
overlay/        files installed onto the device (services, udev, config)
tools/          boot image packing, flash helpers
docs/           hardware notes, driver research
```

## Device

| | |
|---|---|
| SoC | Qualcomm SM8150 (Snapdragon 855) |
| Panels | 2x Samsung AMOLED 1350x1800, DSI-1 + DSI-2 |
| Touch | Own multitouch driver, `surface-duo-touch` (SPI, 045E:0C01) |
| GPU | Adreno 640 (freedreno / Turnip) |
| Wi-Fi / BT | WCN3990 (ath10k / hci_qca) |
| Storage | UFS |
| Boot | ABL, Linux in slot A; `fastboot boot` for testing |
| Modem | SDX55-class via QRTR |

## Building

Kernel cross-compile from Dragon or native on Hydra (aarch64).
Rootfs via pacstrap on Hydra (native aarch64, Asahi).

## References

- `ref-linuxduobench/` (gitignored) — sam1am/linuxduobench clone
- Upstream DT: `arch/arm64/boot/dts/qcom/sm8150-microsoft-surface-duo.dts`
- WOA-Project SurfaceDuoPkg — UEFI (not used here)

## License

GPL-2.0-only for kernel patches. The rest of the project-authored work
is MIT unless a file says otherwise. `tools/qbootctl/surface-duo.patch` is
GPL-3.0, like qbootctl.
