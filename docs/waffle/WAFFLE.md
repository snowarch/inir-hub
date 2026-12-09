# Waffle

Waffle is laid out like Windows 11: a taskbar along the bottom, a Start menu, an Action Center and a Notification
Center. Everything here is set in **Waffle Settings**, which opens with **Super+,**.

Open a specific Hub item with `inir hub open ITEM_ID`. An existing Settings window navigates to the item without restarting.

<!-- preview shot=waffle-start -->

## On your screen

- **Taskbar**: floats along the bottom by default and can sit along the top. **Waffle Settings › Personalization › Taskbar**
  sets its icons, the clock, Desktop Peek and the update badge.
- **Start menu**: one sheet with a round search, your pinned tiles and the apps open now as cards. Click a card to go
  back to that window. Files and Settings sit next to Power. **All apps** lists every app from A to Z: click a letter
  to jump through the alphabet, right-click an app to pin it to the taskbar. **Waffle Settings › Personalization › Waffle Style › Start
  Menu** sets its layout.
- **Action Center**: wide pills that show the state of each toggle, and thick volume and brightness bars that fill with
  your accent. Night Light sits next to brightness.
- **Notification Center**: today on an accent tile, a Focus pill, the notification history and the calendar.
- **Notifications**: each toast starts with its app on a tile. A critical one has a red edge.
- **On-screen display**: a capsule with the icon on an accent well, and the name and percent over a thick bar. Muted
  sound turns it gray.
- **Widgets panel**: a board where each widget is its own card: weather, media, the calendar and the widgets you add
  from the Hub.
- **Task View**: the desktop sinks behind frosted glass. Each workspace wears a name chip, and the search is a pill.
- **Alt+Tab**: cards on one frosted pane, each with its app and title on top. The picked card shows its window live.
- **Clipboard** (**Super+V**): each entry is a card marked text, link, image or pinned. **Ctrl+P** pins the one picked.
- **Lock screen**: a bold white clock over a soft veil, readable on any wallpaper.
- **Power screen** (**Super+Shift+Q**): you on frosted glass over big tiles to lock, sleep, sign out, restart or shut
  down. Task Manager and the firmware settings sit below. The arrows or Tab move, Enter chooses, Esc goes back.

<!-- preview shot=waffle-panels -->

## Where things are in Waffle Settings

**Waffle Style › Start Menu** offers Balanced (pins and running apps), Pinned only and All apps as the initial view.
Every pinned app is reachable in the scrolling grid; the column count, labels and text size are adjustable. Arrow
keys move through the grid, Home/End reach its ends, and the context menu opens, unpins or moves an app to the front.
Size presets change the actual menu dimensions and stay within the screen.

**Waffle Style › Settings UI › Navigation** selects automatic, expanded or compact navigation. The sidebar toggle
remembers the choice after Settings closes; Automatic follows the window width again.

Groups are listed on the left. Open a group to see a card for each page, or choose About at the bottom. The bar at the top says
where you are: click a step of the path to go up, and click the bar, start typing or press **Ctrl+F** to search every
option. **Backspace**, **Alt+Left** or the mouse's back button go back; **Ctrl+PageDown** and **Ctrl+PageUp** move
between groups.

- **General**: audio, battery, time and language, idle and sleep, Game Mode and the calendar.
- **Background**: the wallpaper, one per monitor, transitions, effects and the overview backdrop.
- **Interface**: display scaling, notifications, the floating tools (**Super+G**), the on-screen display and the lock
  screen.
- **Waffle Style**: Alt+Tab, Task View, Start, the Widgets panel, weather and the calendar.
  In Alt+Tab, Tab and the arrows move the pick and the window switches when you let go of Alt or press Enter; Esc
  leaves focus where it was. With Alt still held, the auto-hide delay switches to the pick on its own.
- **Gowall**: recolours an image with your palette, pixelates or upscales it.

## Its looks

**Waffle Settings › Personalization › Themes** picks the colour theme. Waffle keeps its own layouts. With **Take style from Material**
on (the default) it also wears Material's global style (Aurora or Liquid glass, Angel, Editorial type...) and its transparency,
chosen right below. Switch it off and Waffle is plain Fluent whatever Material uses. Colours follow the wallpaper unless you pick a theme: [Colours and themes](THEMING_PRESETS.md).

## Jay compositor

Desktop focus and fullscreen use the native window state.

On Jay, Settings exposes supported window, input and graphics configuration through the family’s native controls. Display exposes the active monitor’s tearing policy and, when supported by the monitor, variable refresh policy. Changes apply immediately through Jay and are saved as output-specific TOML rules when the compatible iNiR accelerator is installed. With an older accelerator, monitor policy changes apply to the current session only; other configuration controls wait for the updated helper. Graphics defaults are separate from the active monitor’s policy; other per-device and output options remain in Jay’s Control Center. Settings preserves existing TOML rules and shortcuts. Changes take effect on Jay’s reload; options that require a new login are marked in their descriptions.

## Memory under pressure

Closed retained panels now release their object trees when system memory is low, after their exit transition. Normal warm reopening is unchanged. In a development A/B test (three Action Center cycles, Niri software-rendered nest at 1280×720, qs-rs 4fb339c, previous Hub revision 4550924f), median shell PSS after simulated pressure fell from 333.85 to 313.61 MiB and the object census from 4,710 to 2,091. These are workload-specific development measurements, not released-build or physical-GPU benchmarks.
