# linuxduobench 92-patch series audit vs Linux 7.3

Audited 2026-12-10. The linuxduobench series targets v6.19; we're
building on v7.3 stable (7.3.8). This audit categorizes each patch
by upstream status to determine what we need to carry.

Upstream status is based on web research (author activity, mailing list
posts, maintainer acks). **Must be verified against the real 7.3 tree**
before trusting the "likely upstream" calls.

## Summary

| Category | Likely upstream | Must carry | Uncertain | Skip |
|---|---|---|---|---|
| HID/SPI touch (0001-0011) | 1 | 10 | 0 | 0 |
| BT/Wi-Fi/pwrseq (0012-0021) | 8 | 0 | 3 | 0 |
| fastrpc (0022) | 0 | 0 | 1 | 0 |
| ath10k quirk (0023-0024) | 0 | 0 | 2 | 0 |
| Charger/SMBX (0025-0034) | 6 | 4 | 0 | 0 |
| Display DSI/DP (0035-0040) | 1 | 1 | 3 | 1 |
| Video/camera (0041-0043) | 1 | 2 | 0 | 0 |
| Panel + spi-hid-duo (0044-0045) | 0 | 2 | 0 | 0 |
| Device tree - Duo (0046,0050,0054,0058,0060,0064,0072,0087) | 0 | 8 | 0 | 0 |
| Defconfig fragments (0048,0049,0052,0056,0057,0061,0065,0066,0073) | 0 | 0 | 0 | 9 |
| Boot logo (0047) | 0 | 0 | 0 | 1 |
| Audio ASoC/QDSP6 (0051,0053,0055,0068-0072) | 0 | 6 | 2 | 0 |
| GPU DRM/MSM (0074-0086) | 8-13 | 0 | 0-5 | 0 |
| Haptics/clock/misc (0088-0090) | 1 | 0 | 2 | 0 |
| **Total** | **~26** | **~33** | **~13** | **~11** |

Carry set after verification: estimated **~40-45 patches**.

## Definitely must carry (device-specific, never submitted upstream)

### Touch (11 patches)
Not carried since 2026-12-11: replaced by our own driver, `patches-7.3.8/0009`.
- 0002-0011: HID-over-SPI generic transport (still under upstream review, v4+ Jun 2026)
- 0045: spi-hid-duo — Duo-specific digitizer transport (~2900 lines)

### Panel (1 patch)
- 0044: drm/panel: Microsoft Surface Duo panels

### Device tree (8 patches)
- 0046: describe workbench hardware
- 0050: one board DT
- 0054: skin thermistors
- 0058: UFS clocks at 300 MHz
- 0060: load ADSP firmware
- 0064: enable IPA
- 0072: speaker audio routing
- 0087: leave BT address to userspace

### Audio (6 patches)
- 0051: wcd934x: no headset detection without jack
- 0068: q6core: register custom topologies with size
- 0069: q6routing: use backend's own copp topology
- 0070: q6afe: use port's own topology and calibration
- 0071: sdm845: allow link's backend format override
- 0072: DT: speaker with own tuning (counted above)

### SM8150 subsystem enablement (5 patches)
- 0042: media: venus: add SM8150 IRIS1 (video codec)
- 0043: media: qcom: camss: add SM8150 (camera)
- 0062: net: ipa: add IPA v4.1 SM8150 (mobile data)
- 0063: dt-bindings: net: qcom,ipa: SM8150 compatible
- 0037: drm/msm/dp: add qcom,sm8150-dp

### Charger local fixes (4 patches)
- 0031-0034: qcom_smbx bugfixes (linuxduobench-authored)

## Likely already upstream in 7.3 (verify against tree)

### Rob Clark GPU series (~13 patches, 0074-0086)
VM_BIND preparation, per-process page tables, queue lock rework.
From the drm/msm maintainer at Qualcomm. Very high chance merged.

### Baryshkov WCN3990 series (~8 patches, 0012-0020)
Bluetooth pwrseq, Wi-Fi ath10k pwrseq, DT updates for reference boards.
Power sequencing core (0019-0020) confirmed merged in v7.0-rc1.

### Connolly charger series (~6 patches, 0025-0030)
qcom_smbx rename, prep work, SMB5 basics. From Linaro, applied by
Sebastian Reichel. Landed ~6.16.

### DSI bonded panel fix (0059)
Neil Armstrong's re-apply PLL parents at power-on. Landed Oct 2025.

### Display clock fix (0088)
dispcc-sm8250 parent PLL enable. Common pattern, likely merged.

## Skip (replace with our own)

- 0039: TEMPORARY no error snapshots — debug hack
- 0047: custom boot logo — cosmetic
- 0048,0049,0052,0056,0057,0061,0065,0066,0073: defconfig fragments — write duo1_defconfig

## Uncertain (check against 7.3 tree)

- 0014: ath10k pwrseq (may have merged with BT series)
- 0021: sm8150 uart13 DT node
- 0022: fastrpc sensors PD heap fix
- 0023-0024: ath10k host-cap-skip DT quirk
- 0035: DSI DSC slices in one packet
- 0036: DSI command-mode MDP burst off
- 0038: DP skip register snapshot while off
- 0040: QMP combo PHY defer orientation change
- 0053: q6asm-dai failed prepare retryable
- 0055: q6asm-dai close stopped stream
- 0067: drm/msm fbdev shadow buffer flush
- 0089: da7280 FF_RUMBLE haptics
- 0090: drm/msm align GPU iovas to 64 KiB (carried since 2026-12-11 as 0011, extended to small buffers by 0012)

## Verification against v7.3.8 (2026-12-10)

Checked key symbols and drivers in the actual 7.3.8 tree:

### Confirmed upstream in 7.3.8
- **qcom_smbx** charger driver: base driver only (pmi8998/pm660). **Correction
  2026-12-10:** SMB5 / pm8150b (the Duo's charger) is NOT upstream; it comes from
  0025-0034, and upstream changed the driver differently since v6.19. See
  "Port results" below.
- **pwrseq qcom-wcn**: YES (drivers/power/sequencing/pwrseq-qcom-wcn.c)
- **ath10k pwrseq**: YES (snoc.c references it)
- **ath10k 8BIT_HOST_CAP_QUIRK**: YES (ATH10K_SNOC_FLAG_8BIT_HOST_CAP_QUIRK)
- **IPA v4.1**: YES (IPA_VERSION_4_1 in ipa_version.h)
- **BQ27XXX battery**: YES (built-in)
- **DA7280 haptics**: YES (drivers/input/misc/da7280.c)
- **DSI DSC slice_per_pkt**: YES (dsi_host.c has dsc_slice_per_pkt)
- **DPU SM8150 catalog**: YES (dpu_5_0_sm8150.h)
- **Rob Clark GPU VM_BIND/gpuvm**: YES (114 references in msm_gem_vma.c)
- **SM8150 DP**: YES in DTS (falls back to sm8350-dp which is in driver)
- **hci_qca pwrseq**: YES

### Confirmed NOT upstream in 7.3.8 (must carry)
- **HID-over-SPI**: NOT in tree (only goodix-spi, not generic)
- **spi-hid-duo**: NOT in tree
- **Panel driver (Surface Duo)**: NOT in tree
- **Venus SM8150 IRIS1**: NOT in tree
- **camss SM8150**: NOT in tree
- **fastrpc sensors PD**: no specific Duo fix found

### Upstream DTS status
The upstream `sm8150-microsoft-surface-duo.dts` (542 lines) is very basic:
regulators, UFS, USB (peripheral), Wi-Fi supplies, volume keys, bq27742 gauge,
ADSP/CDSP/MPSS/SLPI remoteprocs, da7280 pin. No display, no touch, no charger
configuration, no audio routing, no camera. The linuxduobench DT patches are
essential.

### Revised carry estimate: ~30 patches
- Touch: 11 (HID-over-SPI + spi-hid-duo)
- Panel: 1
- Device tree: 8 (hardware description)
- Audio: 4-6
- Venus IRIS1: 1
- camss SM8150: 1
- Charger local fixes: 2-4 (the SMBX driver is upstream but Duo-specific
  fixes for bogus JEITA etc. still needed)
- DSI/display fixes: 1-3 (uncertain patches need individual checking)

## Port results (2026-12-10)

Patches in `kernel/patches-7.3.8/`, config `kernel/duo1-738.config`. Boots with
both panels, USB networking/SSH, charging and the power key.

- **Already upstream, not needed:** 0035 (DSC slices per packet), 0088 (dispcc
  pixel clock parent enable), uart13 in sm8150.dtsi.
- **Applied as is:** 0044 panel, 0059 DSI PLL parents at power-on.
- **Ported:** 0036 (header context only), Duo DT files (final v6.19 state).
- **Charger:** whole v6.19 `qcom_smbx.c` carried for now; a real merge of
  0025-0034 onto the 7.3 driver is still owed.
- **New problems on 7.3, fixed by our patches:**
  - RPMh regulator read-back (new in 7.x) times out on SM8150 and stalls the RSC:
    boot hangs at the Microsoft logo. Read-back is now off by default
    (`qcom_rpmh_regulator.readback=1` turns it on).
  - The first display power-on now happens during panel probe, before DSI0's
    PHY PLL runs, so 0059's re-parent fails and the left panel gets no clock
    (dark, or flashing via FIFO errors). The DSI host now holds the PHY PLL up
    while re-applying the parents.

## Still to port
- Touch: HID-over-SPI + spi-hid-duo (~11)
- Audio routing (4-6), Venus IRIS1, camss SM8150
- Proper charger merge (above)
