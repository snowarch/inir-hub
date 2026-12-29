pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "../state"
import "../components"

// Universal surface host rendering CastBody in Overlay or FloatingWindow mode with smooth motion.
Item {
    id: root

    property bool open: false
    property bool windowed: false
    readonly property alias frame: cardFrame
    readonly property real d: CastStyle.density
    readonly property real pad: Math.round(16 * root.d)

    readonly property real availW: root.width > 0 ? root.width : (root.QsWindow.window?.screen?.width ?? 1366)
    readonly property real availH: root.height > 0 ? root.height : (root.QsWindow.window?.screen?.height ?? 768)

    implicitWidth: CastState.panelTargetWidth
    implicitHeight: Math.round(panelBody.naturalHeight + root.pad * 2)

    property real presence: root.windowed ? 1.0 : 0.0

    function syncMotion(): void {
        if (root.windowed) {
            enterAnim.stop()
            exitAnim.stop()
            root.presence = root.open ? 1.0 : 0.0
            if (root.open)
                panelBody.forceActiveFocus()
            return
        }
        enterAnim.stop()
        exitAnim.stop()
        const anim = root.open ? enterAnim : exitAnim
        anim.from = root.presence
        anim.start()
        if (root.open)
            panelBody.forceActiveFocus()
    }

    Component.onCompleted: root.syncMotion()
    onOpenChanged: root.syncMotion()
    onWindowedChanged: root.syncMotion()

    NumberAnimation {
        id: enterAnim
        target: root
        property: "presence"
        to: 1.0
        duration: CastStyle.emergeDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: CastStyle.emergeCurve
    }

    NumberAnimation {
        id: exitAnim
        target: root
        property: "presence"
        to: 0.0
        duration: CastStyle.recedeDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: CastStyle.recedeCurve
    }

    // Scrim behind the overlay card (disabled in pinned or windowed mode so desktop stays interactive)
    Rectangle {
        anchors.fill: parent
        visible: !root.windowed && !CastState.pinned
        color: CastStyle.scrim
        opacity: 0.48 * root.presence
    }

    // Click outside card closes unpinned overlay
    MouseArea {
        anchors.fill: parent
        enabled: root.open && !root.windowed && !CastState.pinned
        onClicked: CastState.hide()
    }

    Rectangle {
        id: cardFrame
        readonly property real progress: root.presence
        readonly property real targetW: Math.round(Math.min(CastState.panelTargetWidth, root.availW - Math.round(28 * root.d)))
        readonly property real naturalH: Math.round(panelBody.naturalHeight + root.pad * 2)
        readonly property real maxOverlayH: Math.max(Math.round(260 * root.d), root.availH - Math.round(72 * root.d))

        width: root.windowed ? root.availW : cardFrame.targetW
        height: root.windowed ? root.availH : Math.min(cardFrame.maxOverlayH, cardFrame.naturalH)
        x: root.windowed ? 0 : Math.round((root.availW - width) / 2)
        y: root.windowed ? 0 : Math.round((root.availH - height) / 2)
        radius: root.windowed ? 0 : CastStyle.radiusSheet
        color: CastStyle.surface
        border.width: root.windowed ? 0 : 1
        border.color: CastStyle.isAnsi ? CastStyle.hairlineStrong : CastStyle.border
        opacity: root.windowed ? 1.0 : root.presence
        scale: (root.windowed || CastStyle.sharpGeometry) ? 1.0 : (0.96 + 0.04 * root.presence)
        clip: true

        Behavior on width {
            enabled: !root.windowed
            NumberAnimation {
                duration: CastStyle.morphDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: CastStyle.morphCurve
            }
        }
        Behavior on height {
            enabled: !root.windowed
            NumberAnimation {
                duration: CastStyle.morphDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: CastStyle.morphCurve
            }
        }

        // Prevent clicks inside the card from dismissing the overlay
        MouseArea { anchors.fill: parent }

        CastBody {
            id: panelBody
            anchors.fill: parent
            anchors.margins: root.pad
            open: root.open
        }
    }
}
