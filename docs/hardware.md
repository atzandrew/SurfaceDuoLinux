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

- One controller (045E:0C01) on SPI scans both screens: SPI7, IRQ gpio3,
  enable gpio1, reset gpio0, vdd L9A
- Our own driver, `surface-duo-touch` (patch 0009): finds the fingers in the
  kernel and registers one multitouch device per screen. No userspace daemon
- Heatmap mode (feature reports 5 and 65 set to 1): input report 13 = right
  screen, 63 = left, about 100 a second while touched, then about 10 empty
  frames. Silent when idle
- A frame is 21 x 27 bytes, 180 = untouched, about 80 under a finger. The
  outermost rows and columns only repeat their neighbours, so 19 x 25 cells are
  measured. Rows run right to left, columns top to bottom
- A fingertip covers up to about 26 connected cells, a palm 77 or more
- Panel mapping: KWin's `kcminputrc` (it ignores the udev `WL_OUTPUT` hint)
- Pen: not supported
- A touch stays where it landed until the finger has moved 24 px (1.5 mm), so
  a tap is not taken for a drag (patch 0010, `DUO_SLOP`)
- Test: `tools/touch-test.qml`, one instance per screen

## Boot

- ABL (Android Boot Loader)
- `fastboot boot` for RAM boot (no writes)
- WOA-Project UEFI available for persistent boot

## Upstream status

- Device tree in mainline: `sm8150-microsoft-surface-duo.dts`
- SM8150 SoC support well established in mainline
- linuxduobench 92-patch series on v6.19 is the reference; many may be upstream by 7.3
