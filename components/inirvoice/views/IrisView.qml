pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.iris.frame
import qs.modules.iris.style
import qs.modules.iris.components
import "../state"
import "../components"

// Faithful iRiS adaptive surface for iNiRVoice: IrisMorphSurface glass & chassis integration
// with safe insets in overlay mode and clean IrisStyle surface in standalone window mode.
Item {
    id: root

    property bool windowed: false
    property bool open: false

    readonly property Item frame: root.windowed ? winLoader.item : overlayLoader.item
    readonly property real d: IrisStyle.density ?? 1.0
    readonly property real baseRadius: typeof IrisStyle.surfaceRadius === "function"
        ? IrisStyle.surfaceRadius("controlCenter", IrisStyle.radiusPanel)
        : (IrisStyle.radiusPanel ?? VoiceStyle.radiusPanel)
    readonly property int pad: typeof FamilyStyle.concentricPad === "function"
        ? FamilyStyle.concentricPad(root.baseRadius, Math.round(16 * root.d))
        : Math.round(16 * root.d)

    readonly property string screenName: root.QsWindow.window?.screen?.name ?? (GlobalStates.focusedScreen?.name ?? "")
    readonly property real screenW: root.QsWindow.window?.screen?.width ?? 1920
    readonly property real screenH: root.QsWindow.window?.screen?.height ?? 1080
    readonly property real availW: root.width > 0 ? root.width : root.screenW
    readonly property real availH: root.height > 0 ? root.height : root.screenH

    readonly property real leftInset: (typeof IrisFrame.safeInset === "function" ? IrisFrame.safeInset("left", root.screenName) : FamilyStyle.frameInset("left")) + Math.round(14 * root.d)
    readonly property real rightInset: (typeof IrisFrame.safeInset === "function" ? IrisFrame.safeInset("right", root.screenName) : FamilyStyle.frameInset("right")) + Math.round(14 * root.d)
    readonly property real topInset: (typeof IrisFrame.safeInset === "function" ? IrisFrame.safeInset("top", root.screenName) : FamilyStyle.frameInset("top")) + Math.round(14 * root.d)
    readonly property real bottomInset: (typeof IrisFrame.safeInset === "function" ? IrisFrame.safeInset("bottom", root.screenName) : FamilyStyle.frameInset("bottom")) + Math.round(14 * root.d)

    readonly property var room: ({
        x: root.leftInset,
        y: root.topInset,
        width: Math.max(340, root.availW - root.leftInset - root.rightInset),
        height: Math.max(300, root.availH - root.topInset - root.bottomInset)
    })

    implicitWidth: VoiceState.panelTargetWidth
    implicitHeight: Math.round(580 * root.d + 2 * root.pad)

    Shortcut {
        sequence: "Escape"
        enabled: root.open
        onActivated: VoiceState.open = false
    }
    Shortcut {
        sequence: "Ctrl+W"
        enabled: root.open
        onActivated: VoiceState.windowed = !VoiceState.windowed
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.open && !root.windowed && !VoiceState.pinned
        onClicked: VoiceState.open = false
    }

    Loader {
        id: winLoader
        anchors.fill: parent
        active: root.windowed
        sourceComponent: Rectangle {
            property real progress: root.open ? 1.0 : 0.0
            color: IrisStyle.surface ?? VoiceStyle.surface

            VoiceBody {
                anchors.fill: parent
                anchors.margins: Math.round(14 * root.d)
                open: root.open
                scrollColor: IrisStyle.subtext ?? VoiceStyle.subtext
            }
        }
    }

    Loader {
        id: overlayLoader
        active: !root.windowed
        sourceComponent: IrisMorphSurface {
            id: surfaceFrame

            open: root.open
            motionSurface: "controlCenter"
            settles: true
            compositorBlurred: true
            ownField: true
            overlay: true
            leasesOnAnyRuntime: true
            fieldBacked: surfaceFrame.chassisLeases
            chassisKey: "inirvoice"
            glass: true
            color: IrisStyle.bodySurface ?? VoiceStyle.surface
            light: typeof IrisStyle.surfaceLight === "function"
                ? IrisStyle.surfaceLight("controlCenter", IrisStyle.wallpaperLight)
                : (IrisStyle.light ?? !VoiceStyle.dark)
            radius: root.baseRadius

            readonly property real naturalHeight: body.naturalHeight + 2 * root.pad
            readonly property string posMode: String(VoiceState.panelPosition || "auto")

            width: Math.round(Math.min(root.room.width, VoiceState.panelTargetWidth))
            height: Math.round(Math.min(root.room.height, surfaceFrame.naturalHeight))

            x: (posMode === "left" || posMode === "top-left" || posMode === "bottom-left")
                ? Math.round(root.room.x)
                : (posMode === "right" || posMode === "top-right" || posMode === "bottom-right")
                    ? Math.round(root.room.x + root.room.width - width)
                    : Math.round(root.room.x + (root.room.width - width) / 2)
            y: (posMode === "top" || posMode === "top-left" || posMode === "top-right" || posMode === "auto")
                ? Math.round(root.room.y)
                : (posMode === "bottom" || posMode === "bottom-left" || posMode === "bottom-right")
                    ? Math.round(root.room.y + root.room.height - height)
                    : Math.round(root.room.y + (root.room.height - height) / 2)

            Behavior on x {
                enabled: surfaceFrame.settled && (IrisStyle.motionEnabled ?? VoiceStyle.motionEnabled)
                NumberAnimation { duration: IrisStyle.morphDuration ?? VoiceStyle.revealDuration; easing.type: Easing.OutCubic }
            }
            Behavior on y {
                enabled: surfaceFrame.settled && (IrisStyle.motionEnabled ?? VoiceStyle.motionEnabled)
                NumberAnimation { duration: IrisStyle.morphDuration ?? VoiceStyle.revealDuration; easing.type: Easing.OutCubic }
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
            }

            VoiceBody {
                id: body
                open: root.open
                anchors.fill: parent
                anchors.margins: root.pad
                scrollColor: IrisStyle.subtext ?? VoiceStyle.subtext
            }
        }
    }
}
