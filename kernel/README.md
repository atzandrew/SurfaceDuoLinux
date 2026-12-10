# Kernel

Target: Linux 7.3 stable + SM8150 Surface Duo 1 patches.

## Approach

The upstream device tree (`sm8150-microsoft-surface-duo.dts`) is in
mainline. linuxduobench carries a 92-patch series on 6.19 that enables
most hardware. Many of those patches may already be upstream by 7.3.
The job is to evaluate each one: skip what's landed, carry what's still
needed, adapt the rest.

## Patches

Patches in `patches/` are numbered and applied in order.

## Config

`duo1_defconfig` — minimal config for the Surface Duo 1 on 7.3.

## Build

Cross-compile on Dragon:
```sh
make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- duo1_defconfig
make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- -j$(nproc)
```

Native on Hydra (aarch64 Asahi):
```sh
make duo1_defconfig
make -j$(nproc)
```
