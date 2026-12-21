# Sensors

All of the Duo's sensors sit behind the sensor DSP (SLPI, Qualcomm SSC); none
are on I2C. Linux reaches them over FastRPC and QRTR:

    SLPI firmware -> /dev/fastrpc-sdsp -> hexagonrpcd -> SSC service (QRTR 400)
                                                          -> libssc -> iio-sensor-proxy
                                                          -> sd1-ssc (hinge, posture, hall)

Sensors on the DSP: accelerometer + gyroscope (LSM6DSO, one per half),
magnetometer (AK991x, one per half), hall (ROHM BU52053NVX), ambient light +
proximity (TXC PA22A), and Microsoft's own `hinge_angle` and `posture`.

## Status: not started at boot

Suspend breaks it (2026-12-21): at resume the DSP's `sensor_process` crashes
(`EX:sensor_process:0x1:frpc_dsp:0x6f`). The kernel restarts the SLPI, but the
FastRPC driver cannot assign its remote-heap pool again (`qcom_scm` assign
-22) and re-probes in a tight loop: udevd, journald and one core near 100 %.
Until both are fixed the services are installed but not enabled; start them
by hand (`systemctl start sd1-sensors sd1-lid`) and do not suspend.

## Pieces

- Kernel patch 0029 (FastRPC): the sensors PD takes its message buffers from
  the reserved remote heap. Without it the DSP faults at iova 0x1fffff000 and
  `sensor_process` crashes on the first attach.
- `packages/hexagonrpcd`: hexagonrpc 0.5.0 + a keep-serving patch.
- `sd1-vendor-copy` (once, as root): copies the sensor configs from vendor_a
  (inside `super`; its place is read from the dynamic-partition table) and the
  DSP libraries from `dsp_a` to `/var/lib/sd1/vendor`. Read-only on the
  Android partitions; the copy keeps the sensors working without Android.
- `sd1-hexagonrpcd.service`: builds the daemon's file tree in
  `/run/hexagon-root` (`sd1-sensors root`) and runs hexagonrpcd. The light and
  proximity configs check an Android property; the RAM copy swaps that check
  for an always-true `soc_id` one. The socinfo values (Surface, MP_A, 16)
  select the Duo's configs in this firmware.
- `sd1-sensors.service`: waits until the light sensor answers, then lets
  iio-sensor-proxy start. Started earlier, iio-sensor-proxy reads 0 lux for good.
- `81-sd1-sensors.rules`: libssc sensor types and the accelerometer mount
  matrix on `fastrpc-sdsp`.

## Hinge and posture

    sd1-ssc hinge_angle     # degrees: 0 closed, 180 flat, 360 folded back
    sd1-ssc posture         # posture code, ..., angle
    sd1-ssc --list hall     # attributes only

Both are on-change sensors: a report about every 100 ms while the hinge moves.
Measured fold (2026-12-21): closed 8, laptop ~100, flat 176-184, folded back
360. Posture codes seen: 2 nearly closed, 3 laptop, 5 flat, 7/10/12 while
folding back, 11 folded back and upright.

## Lid

`sd1-lid` turns the hinge angle into a virtual lid switch (closed below 20
degrees, open above 30). logind and UPower use it, so Plasma's power settings
decide what closing does. `81-sd1-lid.rules` hides it from libinput: with a
lid switch, KWin turns one panel off as the laptop screen and treats the other
as an external monitor, and after resume both panels stayed off. The hinge
sensor is no wake source: opening the Duo does not wake it, the power key does.

## Auto-rotate

Off by default: Plasma counts the Duo as a tablet, so its default ("in tablet
mode") would rotate. The shipped `kwinoutputconfig.json` sets both panels to
Never; it can be turned on per screen in Display settings.
