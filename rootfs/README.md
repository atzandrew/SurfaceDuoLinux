# Rootfs

Arch Linux ARM aarch64 rootfs for the Surface Duo 1.

## Approach

Native pacstrap on Hydra (M2 Air, aarch64 Asahi Linux) — no qemu
needed. The rootfs is a minimal Arch ARM install with the packages
needed for the hardware, then the overlay applied on top.

## Packages (planned)

Base: `base linux-firmware networkmanager openssh`
Desktop: TBD (Plasma Mobile, Phosh, or bare Wayland compositor)
Hardware: `mesa` (freedreno/Turnip), `iptsd` (touch)
