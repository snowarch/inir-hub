# Bluetooth

![Ten seconds of the list with made-up devices: connect, Couldn't connect and Retry, Move sound here, disconnect and reconnect from the header](../../docs/bt-devices/demo.webp)

Your headset first, then every paired device, one click away. The list says something only when something happens:
a device is connecting, it could not connect, or the sound plays somewhere you would not expect.

| Family | Where it shows | How to add it |
| --- | --- | --- |
| iRiS | A list on the Island's Desktop page: the headset you wear with its battery, then your other devices | The Island's Desktop page, add, Bluetooth |
| Material | A card on the desktop: the battery of the device you use, and one click to connect or disconnect it | Edit the desktop, add a widget, Bluetooth |

## What comes first

1. A connected headset leads, with its battery as a ring.
2. Then any other device that is connected.
3. Then the rest: the last one you connected comes first.

## Using it

### Connect a device

Click a device to connect or disconnect it. When you point at a row, it says what the click will do. A device that
does not answer gets up to three tries; then the row says **Couldn't connect** and offers **Retry**. While another
headset plays, it tries only once, because each search can break that headset's sound.

### Where the sound plays

When a headset connects, the sound moves to it and a notice offers **Undo**. When the headset is connected but the
sound plays somewhere else, the panel says where and offers **Move sound here**.

### Disconnect and reconnect

The small button in the header disconnects the headset. It stays at the top, dimmed, and for a few seconds the same
button reconnects it.

### Low battery and Bluetooth off

At 20 % or less the ring turns red, and notices come at 20 % and at 10 %. When Bluetooth is off, the panel says so
and offers **Turn on**.

**Pair new device** opens `blueman-manager` when it is installed.

## How it differs from the built-in Bluetooth list

iNiR already lists your Bluetooth devices: iRiS in its Control Center and on its Bluetooth card, Material in its
sidebar. This widget does not replace them. It adds what they do not do.

| | Built-in lists | This widget |
| --- | --- | --- |
| Order | iRiS: as BlueZ gives them. Material: connected first, then A to Z | The headset first, then what is connected, then the last one you connected |
| A device that does not answer | One try, and no message when it fails | Up to three tries, then **Couldn't connect** and **Retry** |
| Sound on another output | Not shown | The panel says where, and **Move sound here** |
| Reconnect the headset | Find it in the list again | The same button in the header, for a few seconds |
| Battery | Shown (iRiS card, Material sidebar) | Also notices at 20 % and at 10 % |
| From the keyboard | Nothing | `inir bt-devices toggle` and `undo` |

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
