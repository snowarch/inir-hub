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

// iRiS adaptive surface for iNiRPrint (IrisMorphSurface overlay + clean standalone window).
Item {
    id: root

    property bool windowed: false
    property bool open: false

    readonly property Item frame: root.windowed ? winLoader.item : overlayLoader.item
    readonly property real d: IrisStyle.density ?? 1.0
    readonly property real baseRadius: typeof IrisStyle.surfaceRadius === "function"
        ? IrisStyle.surfaceRadius("controlCenter", IrisStyle.radiusPanel)
        : (IrisStyle.radiusPanel ?? PrinterStyle.radiusPanel)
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
        width: Math.max(320, root.availW - root.leftInset - root.rightInset),
        height: Math.max(240, root.availH - root.topInset - root.bottomInset)
    })

    implicitWidth: PrinterState.panelTargetWidth
    implicitHeight: Math.round(600 * root.d + 2 * root.pad)

    Shortcut {
        sequence: "Escape"
        enabled: root.open
        onActivated: PrinterState.open = false
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.open && !root.windowed && !PrinterState.pinned
        onClicked: PrinterState.open = false
    }

    // Standalone OS window mode: clean IrisStyle surface without morph/chassis dependency.
    Loader {
        id: winLoader
        anchors.fill: parent
        active: root.windowed
        sourceComponent: Rectangle {
            property real progress: root.open ? 1.0 : 0.0
            color: IrisStyle.surface ?? PrinterStyle.surface

            PrintBody {
                anchors.fill: parent
                anchors.margins: Math.round(12 * root.d)
                open: root.open
                scrollColor: IrisStyle.subtext ?? PrinterStyle.subtext
            }
        }
    }

    // Overlay mode: IrisMorphSurface glass & chassis integration with safe fallbacks.
    // Keep Loader unsized so it does not overwrite IrisMorphSurface's own x/y/width/height.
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
            chassisKey: "inirprint"
            glass: true
            color: IrisStyle.bodySurface ?? PrinterStyle.surface
            light: typeof IrisStyle.surfaceLight === "function"
                ? IrisStyle.surfaceLight("controlCenter", IrisStyle.wallpaperLight)
                : (IrisStyle.light ?? !PrinterStyle.dark)
            radius: root.baseRadius

            readonly property real naturalHeight: body.naturalHeight + 2 * root.pad
            readonly property real minTargetHeight: Math.round(180 * root.d)
            readonly property string posMode: String(PrinterState.panelPosition || "auto")

            width: Math.round(Math.min(root.room.width, PrinterState.panelTargetWidth))
            height: Math.round(Math.min(root.room.height, Math.max(surfaceFrame.minTargetHeight, surfaceFrame.naturalHeight)))

            x: posMode === "left"
                ? Math.round(root.room.x)
                : posMode === "right"
                    ? Math.round(root.room.x + root.room.width - width)
                    : Math.round(root.room.x + (root.room.width - width) / 2)
            y: posMode === "top"
                ? Math.round(root.room.y)
                : posMode === "bottom"
                    ? Math.round(root.room.y + root.room.height - height)
                    : Math.round(root.room.y + (root.room.height - height) / 2)

            Behavior on x {
                enabled: surfaceFrame.settled && (IrisStyle.motionEnabled ?? PrinterStyle.motionEnabled)
                NumberAnimation { duration: IrisStyle.morphDuration ?? PrinterStyle.revealDuration; easing.type: Easing.OutCubic }
            }
            Behavior on y {
                enabled: surfaceFrame.settled && (IrisStyle.motionEnabled ?? PrinterStyle.motionEnabled)
                NumberAnimation { duration: IrisStyle.morphDuration ?? PrinterStyle.revealDuration; easing.type: Easing.OutCubic }
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
            }

            PrintBody {
                id: body
                open: root.open
                scrollColor: IrisStyle.subtext ?? PrinterStyle.subtext
                anchors.fill: parent
                anchors.margins: root.pad
            }
        }
    }
}
