# hexagonrpcd for the Surface Duo

hexagonrpc 0.5.0 plus one patch: the daemon keeps running after a request it
cannot handle. Without it, the Duo's sensor DSP sends one such request a few
seconds after boot and the daemon exits (upstream issue #23).

Arch Linux ARM has no package for it. Build it on the phone, in a copy of this
folder, and install the result:

    makepkg -s
    sudo pacman -U *.pkg.tar.xz

The `sd1-sensors` service starts it. The recipe follows Alpine's (Dylan Van
Assche). The patch is GPL-3.0-or-later, like the file it changes.
