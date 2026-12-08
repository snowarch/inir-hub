# Bluetooth

Your headset first, then every paired device, one click away.

- **What you wear:** the connected headset with its battery as a ring round it, and whether the sound plays there.
- **Connect that tries again:** a click connects; a device that does not answer gets up to three tries, then the row
  says why in plain words ("It may be off, far away or on another device") and offers **Retry**. While another headset
  plays, it tries once, because repeated searches can break that headset's audio.
- **The sound follows the headset:** when a headset connects, the sound moves to it and a notice says where it was,
  with **Undo**.
- **Battery notices** at 20 % and at 10 %.

It shows as a list on the iRiS Island (Desktop page) and as a card on the desktop. **Pair new device…** opens
`blueman-manager` when it is installed.

## IPC

```kdl
Mod+B { spawn "inir" "bt-devices" "toggle"; }
```

- `inir bt-devices toggle`: connects the device you used last, or disconnects it.
- `inir bt-devices undo`: puts the sound back where it was before the last headset took it.

Permissions: **process** (it sends notices with `notify-send` and opens `blueman-manager`).
