pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.iris.frame
import qs.modules.iris.style
import qs.modules.iris.components
import "../state"
import "../components"

// iRiS adaptive surface for iNiRCalendar (Island morph overlay + framed floating window).
Item {
    id: root

    property bool windowed: false
    property bool open: false

    readonly property alias frame: surfaceFrame
    readonly property real d: IrisStyle.density
    readonly property string outName: root.QsWindow.window?.screen?.name ?? (GlobalStates.focusedScreen?.name ?? "")
    readonly property real surfaceR: IrisStyle.surfaceRadius("controlCenter", IrisStyle.radiusPanel)
    readonly property real leftInset: IrisFrame.safeInset("left", root.outName) + Math.round(16 * root.d)
    readonly property real rightInset: IrisFrame.safeInset("right", root.outName) + Math.round(16 * root.d)
    readonly property real topInset: IrisFrame.safeInset("top", root.outName) + Math.round(16 * root.d)
    readonly property real bottomInset: IrisFrame.safeInset("bottom", root.outName) + Math.round(16 * root.d)

    MouseArea {
        anchors.fill: parent
        enabled: root.open && !root.windowed && !CalendarState.pinned
        onClicked: CalendarState.open = false
    }

    IrisMorphSurface {
        id: surfaceFrame

        open: root.open
        chassisKey: "inircalendar"
        motionSurface: "controlCenter"
        settles: true
        overlay: !root.windowed
        ownField: !root.windowed
        compositorBlurred: !root.windowed
        leasesOnAnyRuntime: !root.windowed
        fieldBacked: !root.windowed && surfaceFrame.chassisLeases
        glass: !root.windowed
        radius: root.windowed ? 0 : root.surfaceR
        color: root.windowed ? IrisStyle.surface : IrisStyle.bodySurface
        light: IrisStyle.surfaceLight("controlCenter", IrisStyle.wallpaperLight)

        width: root.windowed
            ? (root.width > 0 ? root.width : (root.QsWindow.window?.screen?.width ?? 1920))
            : Math.round(Math.min(1160 * root.d, Math.max(320, (root.width > 0 ? root.width : 1920) - root.leftInset - root.rightInset)))
        height: root.windowed
            ? (root.height > 0 ? root.height : (root.QsWindow.window?.screen?.height ?? 1080))
            : Math.round(Math.min(770 * root.d, Math.max(320, (root.height > 0 ? root.height : 1080) - root.topInset - root.bottomInset)))
        x: root.windowed ? 0 : Math.round(root.leftInset + (((root.width > 0 ? root.width : 1920) - root.leftInset - root.rightInset) - width) / 2)
        y: root.windowed ? 0 : Math.round(root.topInset + (((root.height > 0 ? root.height : 1080) - root.topInset - root.bottomInset) - height) / 2)

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        CalendarBody {
            open: root.open
            windowed: root.windowed
            anchors.fill: parent
            anchors.margins: root.windowed
                ? Math.round(10 * root.d)
                : IrisStyle.concentricPad(root.surfaceR, Math.round(14 * root.d))
        }
    }
}
