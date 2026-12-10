# Surface Duo 1 hardware notes

## SoC: Qualcomm SM8150 (Snapdragon 855)

- CPU: 1x Kryo 485 Gold (A76) 2.84 GHz + 3x Gold 2.42 GHz + 4x Silver (A55) 1.8 GHz
- GPU: Adreno 640 (freedreno / Turnip)
- DSP: Hexagon 690 (ADSP, CDSP, SLPI)
- Modem: Snapdragon X24 LTE (SDX55 companion in Duo 1)
- Process: TSMC 7nm

## Displays

- 2x Samsung AMOLED 1350x1800
- DSI-1 and DSI-2
- Panel driver: panel-microsoft-surface-duo (in linuxduobench series)
- Backlights: ae94000 and ae96000, max 1023

## Touch

- HID-over-SPI via spi_hid_duo
- VID:PID 045E:0C01 and 045E:0C02
- Needs iptsd userspace daemon (linux-surface project)

## Boot

- ABL (Android Boot Loader)
- `fastboot boot` for RAM boot (no writes)
- WOA-Project UEFI available for persistent boot

## Upstream status

- Device tree in mainline: `sm8150-microsoft-surface-duo.dts`
- SM8150 SoC support well established in mainline
- linuxduobench 92-patch series on v6.19 is the reference; many may be upstream by 7.3
