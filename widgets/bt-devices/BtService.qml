import QtQuick

// Loaded by the shell while the widget is installed (widget.json "service"), so the sound still moves to a headset,
// the battery notices still come and the IPC still answers with no face on screen.
QtObject {
    readonly property var bluetooth: BtState
}
