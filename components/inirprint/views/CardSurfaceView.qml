pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.modules.common
import "../state"
import "../components"

Item {
    id: root
    property bool windowed: false
    property bool open: false
    property bool anchorBottom: false
    property int cardRadius: PrinterStyle.radiusPanel
    property int edgeOffset: 52
    readonly property alias frame: cardFrame
    readonly property real d: PrinterStyle.density

    readonly property real availW: root.width > 0 ? root.width : (root.QsWindow.window?.screen?.width ?? 1920)
    readonly property real availH: root.height > 0 ? root.height : (root.QsWindow.window?.screen?.height ?? 1080)

    implicitWidth: PrinterState.panelTargetWidth
    implicitHeight: Math.round(body.naturalHeight + 32 * root.d)
    readonly property int enterDuration: Appearance.animation?.elementMoveEnter?.duration ?? 360
    readonly property int exitDuration: Appearance.animation?.elementMoveExit?.duration ?? 180
    readonly property int slideOffset: Math.round((root.anchorBottom ? 24 : -24) * root.d)

    property bool armed: false
    property bool launched: false
    property int launchFrames: 0
    readonly property bool presented: root.windowed ? root.open : (root.open && root.launched)
    readonly property bool warming: !root.windowed && root.armed && !root.launched && cardFrame.progress <= 0

    function syncOpenState(): void {
        if (root.windowed) {
            root.armed = root.open
            root.launched = root.open
            return
        }
        if (root.open) {
            root.launchFrames = 0
            root.launched = false
            root.armed = true
        } else {
            root.armed = false
            root.launched = false
        }
    }

    Component.onCompleted: root.syncOpenState()
    onOpenChanged: root.syncOpenState()
    onWindowedChanged: root.syncOpenState()

    Connections {
        target: root.armed && !root.launched ? root.Window.window : null
        function onFrameSwapped(): void {
            if (++root.launchFrames >= 1)
                root.launched = true
        }
    }

    Timer {
        interval: 60
        running: root.armed && !root.launched
        onTriggered: root.launched = true
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.open && !root.windowed && !PrinterState.pinned
        onClicked: PrinterState.open = false
    }

    Rectangle {
        id: cardFrame
        property real progress: 0.0
        property real panelOpacity: 0.0
        property real panelTranslateY: root.slideOffset

        width: root.windowed ? root.availW : Math.round(Math.min(PrinterState.panelTargetWidth, root.availW - 32 * root.d))
        readonly property real naturalHeight: body.naturalHeight + Math.round(32 * root.d)
        readonly property real minTargetHeight: Math.round(180 * root.d)
        height: root.windowed ? root.availH : Math.min(root.availH - Math.round(90 * root.d), Math.max(cardFrame.minTargetHeight, cardFrame.naturalHeight))
        readonly property string posMode: String(PrinterState.panelPosition || "auto")
        readonly property real padEdge: Math.round(16 * root.d)
        x: root.windowed ? 0
            : posMode === "left" ? padEdge
            : posMode === "right" ? Math.round(root.availW - width - padEdge)
            : Math.round((root.availW - width) / 2)
        y: root.windowed ? 0
            : posMode === "center" || posMode === "left" || posMode === "right" ? Math.round((root.availH - height) / 2)
            : posMode === "top" ? Math.round(root.edgeOffset * root.d)
            : posMode === "bottom" ? Math.round(root.availH - height - root.edgeOffset * root.d)
            : (root.anchorBottom ? Math.round(root.availH - height - root.edgeOffset * root.d) : Math.round(root.edgeOffset * root.d))
        radius: root.windowed ? 0 : root.cardRadius
        color: PrinterStyle.surface
        border.width: root.windowed ? 0 : 1
        border.color: PrinterStyle.border
        opacity: root.warming ? 0.01 : cardFrame.panelOpacity
        scale: root.windowed ? 1.0 : 0.94

        transform: Translate {
            y: root.windowed ? 0 : cardFrame.panelTranslateY
        }

        states: [
            State {
                name: "open"
                when: root.presented
                PropertyChanges {
                    target: cardFrame
                    progress: 1.0
                    panelOpacity: 1.0
                    scale: 1.0
                    panelTranslateY: 0
                }
            },
            State {
                name: "closed"
                when: !root.presented
                PropertyChanges {
                    target: cardFrame
                    progress: 0.0
                    panelOpacity: 0.0
                    scale: root.windowed ? 0.96 : 0.94
                    panelTranslateY: root.slideOffset
                }
            }
        ]

        transitions: [
            Transition {
                to: "open"
                enabled: Appearance.animationsEnabled
                ParallelAnimation {
                    NumberAnimation {
                        target: cardFrame; property: "progress"; from: 0.0; to: 1.0; duration: root.enterDuration
                        easing.type: Easing.BezierSpline; easing.bezierCurve: Appearance.animationCurves?.emphasizedDecel ?? [0.05, 0.7, 0.1, 1, 1, 1]
                    }
                    NumberAnimation {
                        target: cardFrame; property: "panelOpacity"; from: 0.0; to: 1.0; duration: Math.round(root.enterDuration * 0.7)
                        easing.type: Easing.BezierSpline; easing.bezierCurve: Appearance.animationCurves?.standardDecel ?? [0, 0, 0, 1, 1, 1]
                    }
                    NumberAnimation {
                        target: cardFrame; property: "scale"; from: root.windowed ? 0.96 : 0.94; to: 1.0; duration: root.enterDuration
                        easing.type: Easing.BezierSpline; easing.bezierCurve: Appearance.animationCurves?.emphasizedDecel ?? [0.05, 0.7, 0.1, 1, 1, 1]
                    }
                    NumberAnimation {
                        target: cardFrame; property: "panelTranslateY"; from: root.slideOffset; to: 0; duration: root.enterDuration
                        easing.type: Easing.BezierSpline; easing.bezierCurve: Appearance.animationCurves?.emphasizedDecel ?? [0.05, 0.7, 0.1, 1, 1, 1]
                    }
                }
            },
            Transition {
                to: "closed"
                enabled: Appearance.animationsEnabled
                ParallelAnimation {
                    NumberAnimation {
                        target: cardFrame; property: "progress"; to: 0.0; duration: root.exitDuration
                        easing.type: Easing.BezierSpline; easing.bezierCurve: Appearance.animationCurves?.emphasizedAccel ?? [0.3, 0, 0.8, 0.15, 1, 1]
                    }
                    NumberAnimation {
                        target: cardFrame; property: "panelOpacity"; to: 0.0; duration: Math.round(root.exitDuration * 0.7)
                        easing.type: Easing.BezierSpline; easing.bezierCurve: Appearance.animationCurves?.standardAccel ?? [0.3, 0, 1, 1, 1, 1]
                    }
                    NumberAnimation {
                        target: cardFrame; property: "scale"; to: root.windowed ? 0.96 : 0.94; duration: root.exitDuration
                        easing.type: Easing.BezierSpline; easing.bezierCurve: Appearance.animationCurves?.emphasizedAccel ?? [0.3, 0, 0.8, 0.15, 1, 1]
                    }
                    NumberAnimation {
                        target: cardFrame; property: "panelTranslateY"; to: root.slideOffset; duration: root.exitDuration
                        easing.type: Easing.BezierSpline; easing.bezierCurve: Appearance.animationCurves?.emphasizedAccel ?? [0.3, 0, 0.8, 0.15, 1, 1]
                    }
                }
            }
        ]

        Behavior on x {
            enabled: Appearance.animationsEnabled && !root.windowed
            NumberAnimation { duration: 300; easing.type: Easing.BezierSpline; easing.bezierCurve: Appearance.animationCurves?.emphasizedDecel ?? [0.05, 0.7, 0.1, 1, 1, 1] }
        }
        Behavior on y {
            enabled: Appearance.animationsEnabled && !root.windowed
            NumberAnimation { duration: 300; easing.type: Easing.BezierSpline; easing.bezierCurve: Appearance.animationCurves?.emphasizedDecel ?? [0.05, 0.7, 0.1, 1, 1, 1] }
        }
        Behavior on width {
            enabled: Appearance.animationsEnabled && !root.windowed
            NumberAnimation { duration: 300; easing.type: Easing.BezierSpline; easing.bezierCurve: Appearance.animationCurves?.emphasizedDecel ?? [0.05, 0.7, 0.1, 1, 1, 1] }
        }
        Behavior on height {
            enabled: Appearance.animationsEnabled && !root.windowed
            NumberAnimation { duration: 300; easing.type: Easing.BezierSpline; easing.bezierCurve: Appearance.animationCurves?.emphasizedDecel ?? [0.05, 0.7, 0.1, 1, 1, 1] }
        }

        focus: root.open
        Keys.onEscapePressed: PrinterState.open = false

        MouseArea { anchors.fill: parent }

        PrintBody {
            id: body
            open: root.open
            anchors.fill: parent
            anchors.margins: Math.round(16 * root.d)
        }
    }
}
