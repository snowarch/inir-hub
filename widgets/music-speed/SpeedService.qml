import QtQuick

// Loaded while the widget is installed (widget.json "service"), so an app that starts a new stream gets its speed back
// with no face on screen.
QtObject {
    readonly property var speed: Speed
}
