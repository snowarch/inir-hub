pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import qs

// The prompt's own keyboard. iNiR's desktop layer only takes keys for Notes, To-do or edit mode (or, once
// accepted upstream, widgets whose manifest says "keyboardFocus"): without them a click reaches the field but
// typing goes nowhere. So the field lives on its own small surface, in the desktop's layer (under every window),
// exactly over the field's place: a click on it gives it the keyboard on demand, as Notes gets it, and a click
// elsewhere takes the keyboard back. The field it stands for stays in the widget, hidden, and keeps the text.
Scope {
    id: bridge

    required property TextField field
    // Whether the field is on screen and usable (the widget shows its prompt, not a settings page).
    property bool shown: true
    // Called with no argument when Enter is pressed (the field's own submit).
    property var submit: null
    readonly property bool active: loader.active

    property rect _area: Qt.rect(0, 0, 0, 0)
    property var _screen: null

    // Where the field is on its screen. Positions are not bindable across windows: measured on every move.
    function place(): void {
        const window = bridge.field.QsWindow?.window
        if (!window || !window.screen || bridge.field.width <= 0) return
        const at = bridge.field.mapToItem(null, 0, 0)
        const area = Qt.rect(Math.round(at.x), Math.round(at.y), Math.ceil(bridge.field.width), Math.ceil(bridge.field.height))
        // Only a real move updates the surface: the poll below runs often.
        if (area.x !== bridge._area.x || area.y !== bridge._area.y || area.width !== bridge._area.width || area.height !== bridge._area.height)
            bridge._area = area
        if (bridge._screen !== window.screen) bridge._screen = window.screen
    }
    readonly property bool _wanted: bridge.shown && bridge.field.visible && !GlobalStates.widgetEditMode
        && bridge._screen !== null && bridge._area.width > 0
    onShownChanged: Qt.callLater(bridge.place)
    Component.onCompleted: Qt.callLater(bridge.place)

    // Any move of the field or of the widget around it (drag, resize, reflow) re-measures, once per frame at most.
    Timer { id: settle; interval: 16; onTriggered: bridge.place() }
    Connections {
        target: bridge.field
        function onXChanged(): void { settle.restart() }
        function onYChanged(): void { settle.restart() }
        function onWidthChanged(): void { settle.restart() }
        function onHeightChanged(): void { settle.restart() }
        function onVisibleChanged(): void { settle.restart() }
    }
    // The field's ancestors move it too (the widget dragged on the desktop): measured often enough to follow a drag.
    Timer { interval: 100; repeat: true; running: bridge.shown; onTriggered: bridge.place() }

    LazyLoader {
        id: loader
        active: bridge._wanted

        PanelWindow {
            screen: bridge._screen
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0
            anchors { top: true; left: true }
            margins { left: bridge._area.x; top: bridge._area.y }
            implicitWidth: Math.max(1, bridge._area.width)
            implicitHeight: Math.max(1, bridge._area.height)
            WlrLayershell.namespace: "quickshell:ia-copilote-input"
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

            TextField {
                id: input
                anchors.fill: parent
                text: bridge.field.text
                font: bridge.field.font
                color: bridge.field.color
                selectionColor: bridge.field.selectionColor
                selectedTextColor: bridge.field.selectedTextColor
                placeholderText: bridge.field.placeholderText
                placeholderTextColor: bridge.field.placeholderTextColor
                verticalAlignment: bridge.field.verticalAlignment
                leftPadding: bridge.field.leftPadding
                rightPadding: bridge.field.rightPadding
                topPadding: bridge.field.topPadding
                bottomPadding: bridge.field.bottomPadding
                enabled: bridge.field.enabled
                selectByMouse: true
                background: null
                clip: true
                onTextChanged: if (bridge.field.text !== input.text) bridge.field.text = input.text
                onAccepted: if (typeof bridge.submit === "function") bridge.submit()
                Keys.onEscapePressed: input.deselect()
                Connections {
                    target: bridge.field
                    function onTextChanged(): void { if (input.text !== bridge.field.text) input.text = bridge.field.text }
                }
            }
        }
    }
}
