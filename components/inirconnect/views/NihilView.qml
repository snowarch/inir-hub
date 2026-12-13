pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.nihil.style
import "../state"
import "../components"

Item {
    id: root

    property bool windowed: false
    property bool open: false
    readonly property alias frame: surfaceFrame
    readonly property bool windowTransparent: true
    readonly property Region blurRegion: glassPane.region
    readonly property bool blurActive: (NihilStyle.nativeBlurAvailable ?? false) && (root.windowed ? root.open : fold.blurs)

    readonly property real d: ConnectStyle.density
    readonly property real availW: root.width > 0 ? root.width : (root.QsWindow.window?.screen?.width ?? 1920)
    readonly property real availH: root.height > 0 ? root.height : (root.QsWindow.window?.screen?.height ?? 1080)
    readonly property string barEdge: NihilStyle.barEdge ?? "top"
    readonly property bool barVertical: NihilStyle.barVertical ?? false
    readonly property var screenInsets: typeof FamilyStyle.insets === "function"
        ? FamilyStyle.insets(root.QsWindow.window?.screen ?? GlobalStates.focusedScreen)
        : ({ left: 0, top: 0, right: 0, bottom: 0 })
    readonly property real gap: typeof NihilStyle.s === "function" ? NihilStyle.s(10) : Math.round(10 * root.d)
    readonly property real pad: Math.round(16 * root.d)
    readonly property real edgeMargin: NihilStyle.screenMargin ?? Math.round(12 * root.d)
    readonly property string alignment: String(Config.options?.nihil?.dashboard?.alignment ?? "center")

    readonly property real leftInset: (root.screenInsets?.left ?? 0) > 0 ? root.screenInsets.left + root.gap : root.edgeMargin
    readonly property real rightInset: (root.screenInsets?.right ?? 0) > 0 ? root.screenInsets.right + root.gap : root.edgeMargin
    readonly property real topInset: (root.screenInsets?.top ?? 0) > 0 ? root.screenInsets.top + root.gap : root.edgeMargin
    readonly property real bottomInset: (root.screenInsets?.bottom ?? 0) > 0 ? root.screenInsets.bottom + root.gap : root.edgeMargin

    readonly property real roomW: Math.max(0, root.availW - root.leftInset - root.rightInset)
    readonly property real roomH: Math.max(0, root.availH - root.topInset - root.bottomInset)

    implicitWidth: AndroidState.panelTargetWidth
    implicitHeight: Math.round(body.naturalHeight + 2 * root.pad)

    NFold {
        id: fold
        open: root.open && !root.windowed
        rolls: true
    }

    Shortcut {
        sequence: "Escape"
        enabled: root.open
        onActivated: AndroidState.open = false
    }

    Rectangle {
        anchors.fill: parent
        color: NihilStyle.scrim ?? FamilyStyle.scrim
        opacity: root.windowed || AndroidState.pinned ? 0 : fold.value * Math.min(0.28, Number(Config.options?.nihil?.dashboard?.dim ?? 0.22))
        visible: opacity > 0.002
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.open && !root.windowed && !AndroidState.pinned
        onClicked: AndroidState.open = false
    }

    Item {
        id: surfaceFrame

        readonly property real progress: root.windowed ? (root.open ? 1.0 : 0.0) : fold.value
        readonly property real reach: root.windowed ? 1.0 : fold.reach
        readonly property real arrive: root.windowed ? 1.0 : fold.content
        readonly property bool across: root.barVertical

        readonly property real naturalHeight: body.naturalHeight + 2 * root.pad
        readonly property real minTargetHeight: Math.round(130 * root.d)

        width: root.windowed ? root.availW : Math.round(Math.min(root.roomW, AndroidState.panelTargetWidth))
        height: root.windowed ? root.availH : Math.round(Math.min(root.roomH, Math.max(surfaceFrame.minTargetHeight, surfaceFrame.naturalHeight)))

        readonly property real alignedX: root.alignment === "start"
            ? root.leftInset
            : root.alignment === "end"
                ? root.availW - root.rightInset - width
                : root.leftInset + (root.roomW - width) / 2
        readonly property real alignedY: root.alignment === "start"
            ? root.topInset
            : root.alignment === "end"
                ? root.availH - root.bottomInset - height
                : root.topInset + (root.roomH - height) / 2

        x: root.windowed ? 0
            : root.barEdge === "left" ? Math.round(root.leftInset)
            : root.barEdge === "right" ? Math.round(root.availW - root.rightInset - width)
            : Math.round(Math.max(root.leftInset, Math.min(root.availW - root.rightInset - width, surfaceFrame.alignedX)))
        y: root.windowed ? 0
            : root.barEdge === "top" ? Math.round(root.topInset)
            : root.barEdge === "bottom" ? Math.round(root.availH - root.bottomInset - height)
            : Math.round(Math.max(root.topInset, Math.min(root.availH - root.bottomInset - height, surfaceFrame.alignedY)))

        visible: root.windowed ? root.open : fold.shown
        opacity: root.windowed ? 1.0 : fold.fade
        scale: root.windowed ? 1.0 : fold.grow
        transformOrigin: root.barEdge === "left" ? Item.Left
            : root.barEdge === "right" ? Item.Right
            : root.barEdge === "bottom" ? Item.Bottom
            : Item.Top

        transform: Translate {
            x: root.windowed ? 0 : (root.barEdge === "left" ? -fold.lift : root.barEdge === "right" ? fold.lift : 0)
            y: root.windowed ? 0 : (root.barEdge === "top" ? -fold.lift : root.barEdge === "bottom" ? fold.lift : 0)
        }

        Behavior on x {
            enabled: !root.windowed && fold.value > 0.98 && (NihilStyle.motion ?? 1) > 0
            NumberAnimation { duration: NihilStyle.durationMedium ?? ConnectStyle.morphDuration; easing.type: Easing.OutCubic }
        }
        Behavior on y {
            enabled: !root.windowed && fold.value > 0.98 && (NihilStyle.motion ?? 1) > 0
            NumberAnimation { duration: NihilStyle.durationMedium ?? ConnectStyle.morphDuration; easing.type: Easing.OutCubic }
        }
        Behavior on width {
            enabled: !root.windowed && fold.value > 0.98 && (NihilStyle.motion ?? 1) > 0
            NumberAnimation { duration: NihilStyle.durationMedium ?? ConnectStyle.morphDuration; easing.type: Easing.OutCubic }
        }
        Behavior on height {
            enabled: !root.windowed && fold.value > 0.98 && (NihilStyle.motion ?? 1) > 0
            NumberAnimation { duration: NihilStyle.durationMedium ?? ConnectStyle.morphDuration; easing.type: Easing.OutCubic }
        }

        NGlass {
            id: glassPane
            visible: root.windowed ? root.open : surfaceFrame.reach > 0.005
            width: root.windowed ? surfaceFrame.width : (surfaceFrame.across ? Math.round(surfaceFrame.width * surfaceFrame.reach) : surfaceFrame.width)
            height: root.windowed ? surfaceFrame.height : (surfaceFrame.across ? surfaceFrame.height : Math.round(surfaceFrame.height * surfaceFrame.reach))
            x: root.windowed ? 0 : (root.barEdge === "right" ? surfaceFrame.width - width : 0)
            y: root.windowed ? 0 : (root.barEdge === "bottom" ? surfaceFrame.height - height : 0)
            radius: root.windowed ? 0 : (NihilStyle.radiusPanel ?? ConnectStyle.radiusCard)
            shadow: root.windowed ? 0 : 1
            followPointer: true
            blurArea: "panels"
            blurred: root.windowed ? root.open : fold.blurs
        }

        MouseArea {
            anchors.fill: root.windowed ? surfaceFrame : glassPane
            acceptedButtons: Qt.AllButtons
        }

        Item {
            id: reveal
            x: root.windowed ? 0 : glassPane.x
            y: root.windowed ? 0 : glassPane.y
            width: root.windowed ? surfaceFrame.width : glassPane.width
            height: root.windowed ? surfaceFrame.height : glassPane.height
            clip: !root.windowed && surfaceFrame.reach < 1

            ConnectBody {
                id: body
                open: root.open
                readonly property real lag: root.windowed ? 0 : (1 - surfaceFrame.arrive) * (typeof NihilStyle.s === "function" ? NihilStyle.s(8) : Math.round(8 * root.d))
                x: -reveal.x + root.pad + (root.barEdge === "left" ? -lag : root.barEdge === "right" ? lag : 0)
                y: -reveal.y + root.pad + (root.barEdge === "top" ? -lag : root.barEdge === "bottom" ? lag : 0)
                width: surfaceFrame.width - 2 * root.pad
                height: surfaceFrame.height - 2 * root.pad
                opacity: surfaceFrame.arrive
            }
        }
    }
}
