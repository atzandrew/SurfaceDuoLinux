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

## Batteries and charging

- Two packs, one per half, each with a BQ27742 gauge: big pack (2707 mAh design) on i2c1, small pack (755 mAh) on
  i2c17. Microsoft's charger code calls the small one pack1 and the big one pack2
- One charger, the PM8150B (`qcom_smbx`, patch 0026). Charge voltage 4.40 V, 4.20 V between 45 and 60 degC; charging
  stops below 0 and above 60 degC. Before patch 0026 the driver used the PMI8998 register scales: the real charge
  voltage was 4.69 V, the charge current twice the set value, and 1 A was drawn from USB 2.0 ports
- The small pack charges through a current limiter set by six PM8150L GPIOs (code bits 0-5 = gpio11, gpio10,
  gpio1-4); gpio8 and gpio5 disconnect pack1 and pack2. The bootloader leaves code 0x03 (42 mA), so before the pack
  manager the small pack hardly charged and ran flat first
- Pack manager (`surface-duo-battery-packs`, patch 0028), a port of Microsoft's `ms-chg.c`:
  - on battery, and on a weak supply (5 V x input limit <= 4.5 W, e.g. a USB 2.0 port): limiter code 0x23, the
    hardware default. The big pack then charges the small one (about 130 mA measured)
  - on a stronger supply: charge rate per pack by state of charge (100 / 70 / 50 % of capacity below 50 / 80 /
    100 %), JEITA per pack, and the small pack's limit set from its gauge current. Measured 2026-12-21 on a wall
    charger: small pack 470 mA (target 562, within the 100 mA margin), big pack 1.3-1.5 A
  - a full pack is disconnected while the other still charges; both are reconnected at shutdown
  - a gauge fault or a persistent imbalance stops charging (Android restarts the phone instead)
  - state: `/sys/kernel/debug/surface_duo_battery_packs`; `surface_duo_battery_packs.dry_run=1` on the kernel
    command line computes without driving anything
- The device tree sets the eight pins to code 0x23 with both packs connected when the pin controller registers, so
  they are safe even if the pack manager does not load
- Gauge health reports the BQ27742 cell protector (patch 0027): over-voltage, or "unspecified failure"
- Not used yet: the SMB1381 second charger (faster charging), USB PD voltages above 5 V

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
