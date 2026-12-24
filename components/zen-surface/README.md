# Zen Surface

The shell's own glass behind Zen Browser's windows, and Zen made see-through for it. Each panel family gives it the glass
of its own bar, and when that changes the pane behind the window changes with it, without a restart.

- Its options open from the app launcher or with `inir zen-surface toggle`. `inir zen-surface flip` turns the glass
  on and off.
- Worn with every panel family, on Niri: Material, iRiS, Waffle and NiHiL.
- Zen has to be see-through, and Niri's own blur has to be off behind it, or it covers the glass. For the first there is a
  switch in the options, so no Zen mod is needed, and what Transparent Zen offers (colour, picture, logo,
  compact sidebar, movement), and the address bar on glass, can be chosen there.
- Recommended: the [Zen Internet](https://addons.mozilla.org/en-US/firefox/addon/zen-internet/) extension.
  Websites paint a background of their own, which hides the glass; Zen Internet clears it on the sites it supports. Zen
  Surface works without it; the glass then shows around the page and on pages without a background.
- With one line in Niri's config the glass is the same over other windows too.
- Its options live in `~/.config/inir/plugins/zen-surface.json`. Besides those it writes `niri.kdl` and `zen.css` in its own folder
  and, only with the Zen switch on, a marked block in `user.js` and one line in `userChrome.css` of your Zen profile.
  Turn the switch off before you remove the component. iNiR's and Niri's settings are only read.

What it writes, and what the glass does not do, is in [its page](../../docs/zen-surface/ZEN-SURFACE.md).
