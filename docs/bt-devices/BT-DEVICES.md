# Bluetooth

Your headset first, then every paired device, one click away. The list says something only when something happens:
a device is connecting, it could not connect, or the sound plays somewhere you would not expect.

| Family | Where it shows | How to add it |
| --- | --- | --- |
| iRiS | A list on the Island's Desktop page: the headset you wear with its battery, then your other devices | The Island's Desktop page, add, Bluetooth |
| Material | A card on the desktop: the battery of the device you use, and one click to connect or disconnect it | Edit the desktop, add a widget, Bluetooth |

## Using it

- **Connect or disconnect**: click a device. When you point at a row, it says what the click will do.
- **The headset you wear** sits at the top, with its battery as a ring around it. The small button on the right
  disconnects it. For a few seconds after that, the same button reconnects it.
- **Where the sound plays**: when a headset connects, the sound moves to it and a notice offers **Undo**. When the
  headset is connected but the sound plays somewhere else, the list says where and offers **Move sound here**.
- **When a device does not answer**: it tries up to three times, then the row says **Couldn't connect** and offers
  **Retry**. While another headset plays, it tries only once, because each search can break that headset's sound.
- **Battery notices** at 20 % and at 10 %.
- **Bluetooth off**: the list says so and offers **Turn on**.

**Pair new device** opens `blueman-manager` when it is installed.

## Commands

```kdl
Mod+B { spawn "inir" "bt-devices" "toggle"; }
```

| Command | What it does |
| --- | --- |
| `inir bt-devices toggle` | Connects the device you used last, or disconnects it. |
| `inir bt-devices undo` | Moves the sound back to where it played before the last headset took it. |

## What it needs

BlueZ, which iNiR uses already. `blueman` is optional, for pairing new devices.

It asks for the **process** permission: it sends notices with `notify-send` and opens `blueman-manager`. It sends
nothing off your computer. To put the device you used last first, it keeps the addresses of your last 12 devices in
the widget's own settings, on your computer.
