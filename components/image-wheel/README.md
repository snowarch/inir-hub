# Image Wheel

Select images in your file manager, open Image Wheel and pick a format from the wheel: a copy in PNG, JPG, WebP or
AVIF is written beside each image. The originals are never touched, and an existing file is never overwritten
(`photo.webp` becomes `photo-1.webp`).

## Works with

- **GNOME Files** (Nautilus)
- **iNiR Files**

Both are tested: select images in either one and the wheel picks them up. Nemo, Thunar, Dolphin, PCManFM and Caja
get the same Ctrl+C treatment and should work too, but they are not tested.

## Open it

- With the mouse: select the images, then open **Image Wheel** from your family's app launcher.
- With a key (the handy way). Add to `~/.config/niri/config.d/90-user-extra.kdl`:

  ```kdl
  binds {
      Mod+Alt+Space repeat=false { spawn "inir" "image-wheel" "toggle"; }
  }
  ```

  Click an image in GNOME Files or iNiR Files, hold Super+Alt, tap Space, move the mouse towards a format and release Alt.

## Pick a format

- Point at it and release Alt, or click it, or press its number (1 PNG, 2 JPG, 3 WebP, 4 AVIF), or Enter.
- Escape, a right click or a click in the middle closes the wheel without converting.
- JPG has no transparency: transparent parts become white, and only the first frame of an animation is kept.

## How it finds the images

When the focused window is a file manager (GNOME Files, iNiR Files, Nemo, Thunar, Dolphin, PCManFM, Caja), Image Wheel presses
Ctrl+C in it and reads the copied files from the clipboard, so the selection replaces what you had copied. In any
other window it only reads what is already on the clipboard; copy files yourself first.

## Needs

`python3`, `wl-clipboard` (`wl-paste`), `wtype` and ImageMagick (`magick`, or `convert` from ImageMagick 6). AVIF
needs ImageMagick built with libheif. A missing program is named in a notification.

## IPC

- `inir image-wheel toggle`: open the wheel for the selected images, or close it.
- `inir image-wheel close`: close it.
