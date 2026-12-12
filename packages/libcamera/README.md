# libcamera for the Surface Duo

Arch's libcamera 0.7.2 package plus four patches:

1. the IMX351 sensor: gain curve, black level, control delays (all measured)
2. the lens stays closed until something moves it. Otherwise WirePlumber keeps
   the whole camera module powered
3. a tuning file with a colour matrix for the sensor
4. white balance ignores clipped pixels and the exposure avoids large clipped areas.
   Before, a bright white wall turned green

Build on the phone, in a copy of this folder, and install the result:

    makepkg -s
    sudo pacman -U *.pkg.tar.xz

A newer libcamera from Arch replaces these packages on `pacman -Syu`. The camera
still works then, but dark and pale: port the patches and build again.

The recipe is based on Arch's. The patches follow the licences of the files they
change (LGPL-2.1-or-later, tuning file CC0-1.0).
