# Material

Material (ii) is the default family: a bar on an edge, two sidebars, a dock and an overview, in ten global styles.
Everything here is set in **Settings**, which opens with **Super+,**.

Open a specific Hub item with `inir hub open ITEM_ID`. An existing Settings window navigates to the item without restarting.

<!-- preview shot=material-bar -->

## On your screen

- **Bar**: along the top by default. **Settings › Quick › Bar position** puts it on any edge, and **Settings › Bar**
  sets its look, its corners and which modules sit in each of its five zones.
- **Dock**: **Settings › Dock** turns it on and sets its position, how it reveals itself and the window previews.
  A hidden bar or dock opens when the pointer rests on its edge for a moment, not on a quick pass, and stays a
  little after the pointer leaves.
- **Left sidebar**: AI chat, YT Music, the Wallhaven browser, the translator and the world clock. On iNiR's runtime
  (qs-rs) it can also hold **Web Apps** (**Settings › Sidebars › Web Apps**): Discord, YouTube Music and the other web
  apps from the Hub. They need Qt WebEngine, a one-time download of about 110 MB that `inir update` brings while the
  tab is on. If it is missing, the tab says so and has a **Download** button.
- **Right sidebar**: quick toggles, sliders, the notification history and the calendar. Both sidebars are arranged in
  **Settings › Sidebars**. A right click on Wi-Fi or
  Bluetooth opens its list; a press on VPN opens the VPNs, and it shows by itself once there is one. Add the first from
  the Wi-Fi list or by searching **Choose a VPN**.
- **Overview**: **Super+Space** shows your workspaces and searches apps and [actions](GLOBAL_ACTIONS.md).
  **Settings › Panels › Overview › Under the search** changes what it opens on: workspaces, a plain list of apps with the
  most used first, a grid of apps, the dashboard, or the search alone.
- **Dashboard**, **Orbit** and the **Workspace Strip** are optional panels, each with its own page in Settings.

<!-- preview shot=material-sidebars -->

## Dashboard layouts

**Settings › Dashboard › Appearance › Responsive layout** chooses automatic columns, fixed columns or one scrolling
stack. Automatic uses three columns on a wide panel, two on a medium panel and one on a narrow panel, without changing
the saved order of your widgets. Editing still exposes the three source columns.

**Dashboard › Layout › Presets** offers Overview, Focus, Media and Minimal. Choosing a preset keeps the previous
arrangement; **Restore saved layout** brings it back. You can then move, add and remove cards with the existing editor.

**Modules › Interface › Settings UI** also controls the density and width of the Settings navigation in both
Expressive and Classic designs.

## Where things are in Settings

The sidebar groups the pages. The pencil at the top of the list (**Arrange** at its foot in the classic design), or
**Settings › Arrange**, reorders or hides them; hidden pages stay in search.

| Group | Pages |
| --- | --- |
| Essentials | Quick (wallpaper, colours, bar position, Game Mode), Hub |
| Appearance | Themes, Effects, Wallpaper, Widgets, Ricelin |
| Shell | Bar, iRiS, Shell Layout, Orbit, Panels, Dock, Sidebars, Dashboard, Modules, Waffle Style, Workspace Strip, Mascot, Arrange |
| System | System (audio, battery, language), AI, Services, Tools, Compositor, Monitors, Advanced, Autostart |
| Reference | Shortcuts, About |

Easy mode shows only the essential pages and sections: **Modules › Interface › Settings UI**, or the tune button in the
classic header.

Settings comes in two designs with the same pages and options. **Expressive** (the default) gives each setting its own
tile beside a wide list of pages; **Classic** is the window of v2.33: a header with your picture, the search and the
actions, a slim list of pages, and every section in its own card. The history button switches between them, at the top
of the page list in Expressive and in the header in Classic; **Modules › Interface › Settings UI › Design** holds the same
choice.

A setting you changed shows a small turning arrow beside it: click it (or focus it and press Space or Enter) and that
setting alone goes back to its default, which the tooltip names. A setting at its default shows none. It covers
iNiR's options and the ones kept in Niri, Umbriel and each desktop widget; what belongs to your machine or to you
(screens, keyboard layout, app rules) has no default to go back to.

## Framed layout

Select **M3** as the bar style (on any edge), then enable **Settings › Shell Layout › Frame › Framed layout**.
The bar and dock share the screen frame, including the dock’s curved connection to any of its four edges.
Choose grouped bar sections for separate welded left, centre and right bodies, or turn grouping off for a continuous bar.
Adjust the frame width and its curves in the same section: corner radius, join radius, the radius of the bar's and
dock's own bodies (it follows the frame's corners until changed) and curve smoothing, from plain circular corners (0)
to continuous ones (100). A body too low for its radii leans its side out, so the join and the cap stay one line. Reserve workspace space controls the
frame band; auto-hidden surfaces retract into it, and a pinned dock reserves its full depth. Bar module layouts, dock icons, drag reordering and previews remain available.
Framed temporarily uses the M3 dock face and replaces its independent background and lift.
The left and right sidebars open as bodies of the frame: they grow from its band with the same joins and take the
frame's surface instead of their own background. They slide, reveal or swing from their edge; the other animations return when Framed is off.
Disabling Framed restores the saved dock style, lift and background options. If both bar and dock were
placed on the same edge, the dock uses the opposite edge in Framed. Other bar layouts leave the
Framed preference intact but inactive.

Outside Framed, **Settings › Dock › Notch** offers separate corner and join radius controls for the edge-attached dock;
curve smoothing is shared with the frame.

## Compositor glass

**Settings › Effects** offers the default blur backend, per-area overrides and background opacity. On Niri 26.04+
with compositor blur enabled, Material and Cards select native glass automatically for supported surfaces.
Choose Compositor blur explicitly to request it, or Off to disable it. The frame and its attached dock share the
Bars blur policy. Unsupported shapes retain their existing material; the compositor must itself support and enable blur.
On managed Umbriel configurations, native glass uses generated layer rules with alpha thresholds instead of Wayland blur regions. Effects updates refresh those rules; custom compositor configurations remain untouched.
The background opacity control changes the tint, not the opacity of text or icons. **Edge light** sets how bright the
fine line around a glass surface is; 0 removes it. The M3 bar's separate groups and its hugged corners each take their own glass.
Desktop widgets lie on the wallpaper's own surface, so a widget with **Blur** on frosts the wallpaper itself.

## Its looks

**Settings › Themes › Global Style** changes the whole family at once: Material, Cards, Aurora, Liquid, Inir, Angel,
Regalia, ZZZ, Cookie Shapes or [Editorial](EDITORIAL_STYLE.md). Some styles bring their own editor on the same page.
Liquid bends what is behind a surface the way a lens does: soft, clear, with a thin colour
split on its rim. Its editor picks a recipe (Liquid, Clear glass, Soft, Frosted, Drop) and every part of the lens: blur,
tint, bevel, depth, refractive index, dispersion, dome and rim. It bends the wallpaper; with **Windows, blurred**
it lies over the windows, which the compositor blurs (Niri). Colours follow the wallpaper or a colour theme: [Colours and themes](THEMING_PRESETS.md).

## Common changes

- Move everything around by hand: **Settings › Shell Layout**.
- Desktop widgets and their grid: **Settings › Widgets**.
  While you arrange widgets (from the desktop's menu), a selected widget shows grips on its right and bottom
  edges. A month, the upcoming list, notes, to-dos, vitals, uptime, the day's progress, the date, the ticker, the
  visualizer, a picture, a shape and the editorial cards take any width and height there and lay themselves out in it,
  as in v2.33; letting go picks the size (S, M or L) whose layout fits the box. Every other widget grows or shrinks
  whole. S, M or L in its bar puts the plain size back. iRiS's own widget faces keep their three sizes.
  The slider icon opens Quick controls beside the selected widget. The bar and dock guides do not intercept clicks
  or block placement. Use **Look › Every widget** to change shared options on compatible widgets together.
  The wheel scrolls the editor; drag a slider to change its value.
- Blur, glass and animations: **Settings › Effects**. See [Optimization](OPTIMIZATION.md).
- Notifications, Alt+Tab and the floating tools (**Super+G**): **Settings › Panels**.
  In Alt+Tab, Tab and the arrows move the pick and the window switches when you let go of Alt or press Enter; Esc
  leaves focus where it was. With Alt still held, the auto-hide delay switches to the pick on its own.
- Kira, the mascot: **Settings › Mascot**.
- Clipboard history: **Super+V** opens it (it needs `cliphist`); **Settings › Modules** turns the panel on or off.
- Screenshots, text and recording: **Super+Shift+S** opens the region toolbar. Where files go, the snip and the
  recording sound: **Settings › Tools**.
- Lock screen: **Super+Alt+L** locks; **Settings › System › Lock screen** sets what it shows.
- Weather: **Settings › Services › Weather** (place, units, how often it refreshes).

## Jay compositor

The pill and the active-window label use native fullscreen and window state.

On Jay, Settings exposes supported window, input and graphics configuration through the family’s native controls. Display exposes the active monitor’s tearing policy and, when supported by the monitor, variable refresh policy. Changes apply immediately through Jay and are saved as output-specific TOML rules when the compatible iNiR accelerator is installed. With an older accelerator, monitor policy changes apply to the current session only; other configuration controls wait for the updated helper. Graphics defaults are separate from the active monitor’s policy; other per-device and output options remain in Jay’s Control Center. Settings preserves existing TOML rules and shortcuts. Changes take effect on Jay’s reload; options that require a new login are marked in their descriptions.

## Memory under pressure

Closed retained panels now release their object trees when system memory is low, after their exit transition. Normal warm reopening is unchanged. In a development A/B test (three overview cycles, Niri software-rendered nest at 1280×720, qs-rs 4fb339c, previous Hub revision 4550924f), median shell PSS after simulated pressure fell from 391.83 to 372.15 MiB and the object census from 5,627 to 3,854. These are workload-specific development measurements, not released-build or physical-GPU benchmarks.
