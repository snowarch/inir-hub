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

// iRiS adaptive surface for iNiRCalendar (Island morph overlay + clean standalone window).
Item {
    id: root

    property bool windowed: CalendarState.windowed
    property bool open: CalendarState.open
    property bool overlayFailed: false

    readonly property Item frame: root.windowed
        ? winLoader.item
        : (root.overlayFailed ? fallbackOverlayLoader.item?.frame ?? null : overlayLoader.item)
    readonly property real d: IrisStyle.density ?? 1.0
    readonly property string outName: root.QsWindow.window?.screen?.name ?? (GlobalStates.focusedScreen?.name ?? "")
    readonly property real surfaceR: typeof IrisStyle.surfaceRadius === "function"
        ? IrisStyle.surfaceRadius("controlCenter", IrisStyle.radiusPanel ?? CalendarStyle.radiusPanel)
        : (IrisStyle.radiusPanel ?? CalendarStyle.radiusPanel)
    readonly property real leftInset: (typeof IrisFrame.safeInset === "function" ? IrisFrame.safeInset("left", root.outName) : FamilyStyle.frameInset("left")) + Math.round(16 * root.d)
    readonly property real rightInset: (typeof IrisFrame.safeInset === "function" ? IrisFrame.safeInset("right", root.outName) : FamilyStyle.frameInset("right")) + Math.round(16 * root.d)
    readonly property real topInset: (typeof IrisFrame.safeInset === "function" ? IrisFrame.safeInset("top", root.outName) : FamilyStyle.frameInset("top")) + Math.round(16 * root.d)
    readonly property real bottomInset: (typeof IrisFrame.safeInset === "function" ? IrisFrame.safeInset("bottom", root.outName) : FamilyStyle.frameInset("bottom")) + Math.round(16 * root.d)

    MouseArea {
        anchors.fill: parent
        enabled: root.open && !root.windowed && !CalendarState.pinned
        onClicked: CalendarState.open = false
    }

    // Standalone OS window mode: clean IrisStyle surface without morph/chassis dependency
    Loader {
        id: winLoader
        anchors.fill: parent
        active: root.windowed
        sourceComponent: Rectangle {
            property real progress: root.open ? 1.0 : 0.0
            color: IrisStyle.surface ?? CalendarStyle.surface
            CalendarBody {
                anchors.fill: parent
                anchors.margins: Math.round(10 * root.d)
                open: root.open
                windowed: true
            }
        }
    }

    // Overlay mode: full IrisMorphSurface glass & chassis integration
    // Keep Loader unsized so it does not overwrite IrisMorphSurface's own x/y/width/height.
    Loader {
        id: overlayLoader
        active: !root.windowed && !root.overlayFailed
        onStatusChanged: {
            if (status === Loader.Error) {
                console.warn("[iNiRCalendar] IrisMorphSurface failed to load; falling back to CardSurfaceView")
                root.overlayFailed = true
            }
        }
        sourceComponent: IrisMorphSurface {
            id: surfaceFrame

            open: root.open
            chassisKey: "inircalendar"
            motionSurface: "controlCenter"
            settles: true
            overlay: true
            ownField: true
            compositorBlurred: true
            leasesOnAnyRuntime: true
            fieldBacked: surfaceFrame.chassisLeases
            glass: true
            radius: root.surfaceR
            color: IrisStyle.bodySurface ?? IrisStyle.surface ?? CalendarStyle.surface
            light: typeof IrisStyle.surfaceLight === "function"
                ? IrisStyle.surfaceLight("controlCenter", IrisStyle.wallpaperLight ?? CalendarStyle.accent)
                : Qt.color("transparent")

            readonly property real hostW: root.width > 0 ? root.width : (root.QsWindow.window?.screen?.width ?? 1920)
            readonly property real hostH: root.height > 0 ? root.height : (root.QsWindow.window?.screen?.height ?? 1080)
            width: Math.round(Math.min(1160 * root.d, Math.max(320, hostW - root.leftInset - root.rightInset)))
            height: Math.round(Math.min(770 * root.d, Math.max(320, hostH - root.topInset - root.bottomInset)))
            x: Math.round(root.leftInset + ((hostW - root.leftInset - root.rightInset) - width) / 2)
            y: Math.round(root.topInset + ((hostH - root.topInset - root.bottomInset) - height) / 2)

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
            }

            CalendarBody {
                open: root.open
                windowed: false
                anchors.fill: parent
                anchors.margins: FamilyStyle.concentricPad(root.surfaceR, Math.round(14 * root.d))
            }
        }
    }

    // Safe fallback if the installed iRiS version lacks newer IrisMorphSurface properties
    Loader {
        id: fallbackOverlayLoader
        anchors.fill: parent
        active: !root.windowed && root.overlayFailed
        sourceComponent: CardSurfaceView {
            open: root.open
            windowed: false
            cardRadius: Math.round(root.surfaceR)
        }
    }
}
