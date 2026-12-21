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

## GPU

- OpenGL is Mesa freedreno (`FD640`) on mainline `msm`, not software rendering.
- The GPU reads UBWC flag data from the start of the 64 KiB block a buffer is
  in. Buffers placed mid-block gave `gpu fault ... READ TRANSLATION CCU` and
  GPU resets in KWin and plasmashell. Patches 0011 and 0012 align them.
- Measured 2026-12-11: 250+ faults and 6 resets in 35 minutes without the
  patches, 5 and 1 in about 4 minutes with 0011 only, none in the first 10
  minutes with both.
- Both panels run at 60 fps together (300 hardware frames each in 5 s, light
  full-screen animation). Nothing is sent while the picture is still.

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
- A touch that lands on the outermost cells is reported 40 px in until it moves
  (patch 0013, `DUO_RIM`): the floating Plasma panel ignores touches on its
  margin. A swipe that must start on the last pixel (KWin touch edges) would not
  work; none is set up
- Test: `tools/touch-test.qml`, one instance per screen

## I2C devices

Checked 2026-12-11 against Android's overlay for this board (DV_A, dtbo 0), its
boot log and the bus itself.

| Bus | Address | Device | State |
|---|---|---|---|
| i2c1 (884000) | 0x4a | DA7280 haptics | works (see Haptics) |
| | 0x55 | BQ27742 gauge | works |
| | 0x44 | SMB1381 second charger | `smb1381` (patch 0016): idle + monitoring only |
| i2c4 (890000) | 0x43 | FSA4480 USB-C audio/SBU switch | driver bound, not tested with a display |
| i2c17 (c80000) | 0x55 | BQ27742 gauge | works |
| CCI0 master 1 | 0x1a | Sony IMX351 camera | `imx351` (patch 0015) + camss (0014) |
| | 0x0c | DW9800L autofocus lens | `dw9719` |
| | 0x50 | M24C64 camera calibration EEPROM | `at24`, read-only |

Not fitted: SMB1355, SMB1390 (i2c4), MAX34417 (i2c1 and i2c19). They do not
answer and Android disables them. i2c19 (c88000) has nothing on it and every
transfer times out, so it is off.

- SMB1381: registers are 16 bit; those from 0xa0 up in a block need 0xa5
  written to 0xd0 of that block before each write. Android only uses it above
  500 mA input current and splits input and charge current by a table. We keep
  it suspended, as Android does otherwise.
- SMB1381 ADC: both thermistors and the USB input voltage are right. Die
  temperature and battery voltage are not with the published formulas (-32 degC,
  5 % too high). Channels 6 to 8 are at 0x3670, Android's bulk read misses them.

## Sound

- Speaker: WSA8815 amplifier ("SpkrLeft") on the WCD9340 codec, SLIMbus, through the ADSP. One mono speaker
- Microphone: DMIC3 through DEC7, mono. DMIC1, DMIC2 and DMIC3 carry sound, DMIC0, DMIC4 and DMIC5 are silent.
  A second capture channel (DEC8) arrives 21.6 dB low whichever DMIC it reads, DMIC3 included, so it is left off
- No headphone jack: patch 0018 stops the codec reporting a phantom headset
- Speaker tuning runs on the DSP (patches 0020-0023): `avcs-topologies.bin`, `speaker-copp.bin` and
  `speaker-afe.bin` in `/usr/lib/firmware/updates/qcom/sm8150/microsoft/`, made from the stock vendor image
  (`/etc/acdbdata/Surface/region/b`) with linuxduobench's `acdb-topologies.py` and `acdb-cal.py` (device 14,
  `--gain-db 8`). Proprietary, never in git
- 16 bit only (patch 0024). The amplifier is unmuted when the stream starts (patch 0025), so there is no crackle
  when PipeWire opens the speaker. Checked 2026-12-21: clean at 10 % and 50 %
- ALSA profile: `overlay/usr/share/alsa/ucm2/Microsoft/SurfaceDuo/`. The codec's speaker gain stays at 0 dB, the
  volume slider works in software

## Bluetooth

- WCN3998 over UART. `sd1-start-bluetooth.service` restarts the driver after boot and sets the phone's own address
  from persist. Works (checked on two boots, 2026-12-11)

## Haptics and torch

- Haptics: DA7280 (`da7280-haptic`), force feedback `FF_CONSTANT`. Works
- Torch: LED `white:flash`. Works

## Camera

- One IMX351 module for "front" and "rear". Needs `/lib/firmware/sony/imx351.bin`,
  made with `tools/imx351-firmware.py` from the stock vendor image (never in git)
- 3712x2784, 4032x2784, 4032x2268, 2784x2784, 1920x1080, RAW10 BGGR, each
  measured at 30.00 fps; 1920x1080 also at 120.01 fps (vertical_blanking=1012)
- Pixel rate 839.68 MHz (727.04 MHz for 1920x1080), from the PLL registers
- MCLK1 needs the TITAN_TOP power domain on, see patch 0017

### Apps

libcamera's `simple` pipeline with the software ISP on the GPU (Adreno, EGL), from
`packages/libcamera`. Plasma Camera uses it directly; other apps get one PipeWire
source, "Built-in Front Camera" (needs `pipewire-libcamera`).

- Measured on the sensor: gain = 1024 / (1024 - code) within 2 %, exposure linear
  within 0.5 %, black 64 at 10 bits, exposure, gain and frame length act 2 frames
  after the write
- Colour matrix fitted to a home printed chart in room light, so good but not
  exact: average a*b* error 20 without, 8 with it, 8.6 on a second photo in other
  light. No lens shading correction or noise reduction
- No autofocus. The lens rests at 512, sharp from a few metres. A chart held close
  was sharpest at 570
- The DW9800L ignores position writes while it moves. The mainline `dw9719` driver
  steps it every 1 ms when it powers up or down, loses most steps and leaves the
  lens anywhere. Fix that before adding autofocus

## Boot

- ABL (Android Boot Loader)
- `fastboot boot` for RAM boot (no writes)
- WOA-Project UEFI available for persistent boot

## Upstream status

- Device tree in mainline: `sm8150-microsoft-surface-duo.dts`
- SM8150 SoC support well established in mainline
- linuxduobench 92-patch series on v6.19 is the reference; many may be upstream by 7.3
