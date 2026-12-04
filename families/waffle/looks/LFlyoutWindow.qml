pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services

PanelWindow {
    id: root

    required property bool open
    property string namespace: "waffle-flyout"
    property bool keyboardEnabled: true
    property list<Region> blurPieces
    property string from: Lattice.barBottom ? "bottom" : "top"
    property real travel: Lattice.s(24)
    readonly property bool shown: root.open || exit.running
    readonly property real progress: root.open ? 1 : 0
    default property alias content: stage.data
    signal dismissed()

    screen: GlobalStates.focusedScreen ?? Quickshell.screens[0]
    visible: root.shown
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell:" + root.namespace
    WlrLayershell.keyboardFocus: PolkitService.active ? WlrKeyboardFocus.None
        : root.open && root.keyboardEnabled ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors { top: true; bottom: true; left: true; right: true }

    BackgroundEffect.blurRegion: CompositorService.blurRegions && Lattice.blurs && root.open && stage.opacity > 0.6 ? zone : null
    Region { id: zone; regions: root.blurPieces }

    PauseAnimation { id: exit; duration: Lattice.brisk }
    onOpenChanged: if (!root.open) exit.restart()

    MouseArea {
        anchors.fill: parent
        enabled: root.open
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: root.dismissed()
    }

    Item {
        id: stage
        width: root.width
        height: root.height
        focus: root.open
        enabled: root.open
        opacity: root.open ? 1 : 0
        transform: Translate {
            x: root.from === "left" ? -(1 - stage.opacity) * root.travel : root.from === "right" ? (1 - stage.opacity) * root.travel : 0
            y: root.from === "bottom" ? (1 - stage.opacity) * root.travel : root.from === "top" ? -(1 - stage.opacity) * root.travel : 0
        }
        Behavior on opacity {
            NumberAnimation {
                duration: root.open ? Lattice.calm : Lattice.brisk
                easing.type: Easing.BezierSpline
                easing.bezierCurve: root.open ? Lattice.decelerate : Lattice.accelerate
            }
        }
        Keys.onEscapePressed: root.dismissed()
    }
}
