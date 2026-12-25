# Sand Plate

Sand on a metal plate. While music plays the plate shakes, and the sand jumps away from the parts that move and settles along the lines that stay still, as it does on a real humming plate. Pause, and it stays where it landed.

You can also draw: the sand gathers into your drawing and keeps it until you clear it.

## Using it

Edit the desktop and pick Sand Plate. It comes in **Large**, **Medium** and **Small**.

- **With music.** The deepest strong note and the strongest high note pick the pattern, about every four seconds. A higher sound makes finer lines, so slowed music tends to open the pattern up. Louder parts shake harder.
- **With a drawing.** While editing the desktop, open the widget's settings: the pad is on the **Widget** page. Draw on it with the left button, and hold the right one to erase. The sand settles when you let go. Music makes it tremble, but the drawing stays, after a restart too.

## Settings

| Setting | What it does |
| --- | --- |
| Drawing | The pad. **Clear drawing** under it empties it and gives the plate back to the music. There is no undo; your saved drawings stay |
| Line width | How thick the next lines are, 1 to 15. Wide lines also make the eraser bigger. Goes back to 3 when the shell restarts |
| Saved drawings | Name the drawing on the pad and press **Save**. Press a saved one to put it on the plate; that replaces what is there, so save that first if you want it back. Saving under a name you already have replaces that drawing. Delete asks once more |
| Use wallpaper colors | On the **Look** page. The sand and the plate take their hues from your wallpaper's palette. Off: yellow, orange and pink sand on dark red |

## Good to know

- One drawing is shared by every screen the widget is on.
- Very thin lines and small gaps blur: a grain is about a pixel and a half wide. The Large size holds the most detail.
- The graphics card moves and draws the sand. Nothing runs while the music is paused and the sand has settled, or while the desktop is covered.
- It listens to what your computer plays through the shell's own visualizer (`cava`), and only while a player is playing. Nothing is recorded, and it uses no internet.

## Changing the shaders

`shaders/*.frag` are the sources of the `.qsb` files beside them:

```sh
/usr/lib/qt6/bin/qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -O -o step.frag.qsb step.frag
```
