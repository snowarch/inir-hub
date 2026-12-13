pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.nihil.style
import "../state"
import "../components"

// NiHiL glass host for iNiRCalendar: compositor blur in overlay mode, frosted glass in windowed mode.
Item {
    id: host

    property bool windowed: CalendarState.windowed
    property bool open: CalendarState.open

    readonly property alias frame: panelFrame
    readonly property Region blurRegion: pane.region ?? null
    readonly property bool blurActive: Boolean(NihilStyle.nativeBlurAvailable) && (host.windowed ? host.open : foldAnim.blurs)
    readonly property real pad: Math.round(14 * CalendarStyle.density)
    readonly property real gap: typeof NihilStyle.s === "function" ? NihilStyle.s(12) : Math.round(12 * CalendarStyle.density)
    readonly property real marginFallback: NihilStyle.screenMargin ?? Math.round(14 * CalendarStyle.density)

    readonly property real viewW: host.width > 0 ? host.width : (host.QsWindow.window?.screen?.width ?? 1920)
    readonly property real viewH: host.height > 0 ? host.height : (host.QsWindow.window?.screen?.height ?? 1080)
    readonly property var safeBox: typeof FamilyStyle.insets === "function"
        ? FamilyStyle.insets(host.QsWindow.window?.screen ?? GlobalStates.focusedScreen)
        : ({ left: 0, top: 0, right: 0, bottom: 0 })
    readonly property real padL: (host.safeBox?.left ?? 0) > 0 ? host.safeBox.left + host.gap : host.marginFallback
    readonly property real padR: (host.safeBox?.right ?? 0) > 0 ? host.safeBox.right + host.gap : host.marginFallback
    readonly property real padT: (host.safeBox?.top ?? 0) > 0 ? host.safeBox.top + host.gap : host.marginFallback
    readonly property real padB: (host.safeBox?.bottom ?? 0) > 0 ? host.safeBox.bottom + host.gap : host.marginFallback
    readonly property real freeW: Math.max(0, host.viewW - host.padL - host.padR)
    readonly property real freeH: Math.max(0, host.viewH - host.padT - host.padB)

    NFold {
        id: foldAnim
        open: host.open && !host.windowed
        rolls: true
    }

    Rectangle {
        anchors.fill: parent
        color: NihilStyle.scrim ?? FamilyStyle.scrim
        opacity: host.windowed || CalendarState.pinned ? 0 : foldAnim.value * 0.24
        visible: opacity > 0.002
    }

    MouseArea {
        anchors.fill: parent
        enabled: host.open && !host.windowed && !CalendarState.pinned
        onClicked: CalendarState.open = false
    }

    Item {
        id: panelFrame

        readonly property real progress: host.windowed ? (host.open ? 1.0 : 0.0) : foldAnim.value
        width: host.windowed ? host.viewW : Math.round(Math.min(host.freeW, 1140 * CalendarStyle.density))
        height: host.windowed ? host.viewH : Math.round(Math.min(host.freeH, 760 * CalendarStyle.density))
        x: host.windowed ? 0 : Math.round(host.padL + (host.freeW - width) / 2)
        y: host.windowed ? 0 : Math.round(host.padT + (host.freeH - height) / 2)

        visible: host.windowed ? host.open : foldAnim.shown
        opacity: host.windowed ? 1.0 : foldAnim.fade
        scale: host.windowed ? 1.0 : foldAnim.grow

        NGlass {
            id: pane
            anchors.fill: parent
            visible: host.windowed ? host.open : foldAnim.shown
            radius: host.windowed ? 0 : (NihilStyle.radiusPanel ?? CalendarStyle.radiusPanel)
            shadow: host.windowed ? 0 : 1
            followPointer: true
            blurArea: host.windowed ? "widgets" : "panels"
            blurred: host.windowed ? host.open : foldAnim.blurs
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        CalendarBody {
            id: calBody
            open: host.open
            windowed: host.windowed
            anchors.fill: parent
            anchors.margins: host.windowed ? Math.round(10 * CalendarStyle.density) : host.pad
            opacity: host.windowed ? 1.0 : foldAnim.content
        }
    }
}
