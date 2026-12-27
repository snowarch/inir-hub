pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common.widgets
import "../state"

PanelWindow {
    id: pillWin

    readonly property real d: PrinterStyle.density
    readonly property var sel: PrinterState.selectedPrinter
    readonly property int activeJobs: PrinterState.activeJobCount
    readonly property var topAlert: {
        let best = null
        for (const p of (PrinterState.printers ?? [])) {
            for (const a of (p.alerts ?? [])) {
                if (!best || (a.severity === "critical" && best.severity !== "critical")) best = a
            }
        }
        return best
    }
    readonly property bool selDisconnected: pillWin.sel !== null && pillWin.sel.connected === false
    readonly property bool hasError: PrinterState.errorMessage.length > 0
        || (pillWin.topAlert !== null && pillWin.topAlert.severity === "critical")
        || (PrinterState.printers ?? []).some(p => p.connected !== false && (p.state === "stopped" || !p.acceptingJobs))
    readonly property bool hasLowInk: pillWin.topAlert !== null && pillWin.topAlert.code !== "offline"
    readonly property bool hasActivity: pillWin.activeJobs > 0 || pillWin.hasError || pillWin.hasLowInk
    readonly property bool showPill: PrinterState.barIndicatorEnabled
        && (!PrinterState.barIndicatorAutoHide || pillWin.hasActivity)
    readonly property color statusColor: pillWin.hasError
        ? PrinterStyle.danger
        : (pillWin.activeJobs > 0
            ? PrinterStyle.accent
            : (pillWin.hasLowInk
                ? PrinterStyle.warning
                : (pillWin.selDisconnected ? PrinterStyle.muted : PrinterStyle.success)))
    readonly property string statusLabel: {
        if (pillWin.activeJobs > 0) return Translation.tr("Printing (%1)").arg(pillWin.activeJobs)
        if (pillWin.topAlert !== null) return PrinterState.alertShortLabel(pillWin.topAlert)
        if (pillWin.hasError) return Translation.tr("Printer alert")
        if (pillWin.selDisconnected) return Translation.tr("Disconnected")
        if (pillWin.sel) return String(pillWin.sel.info || pillWin.sel.name)
        return "iNiRPrint"
    }

    screen: GlobalStates.focusedScreen
    visible: pillWin.showPill
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell:inirprint-indicator"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property string pos: String(PrinterState.barIndicatorPosition || "top-right")
    readonly property bool isBottom: pos.indexOf("bottom") === 0
    readonly property bool isLeft: pos.indexOf("-left") >= 0
    readonly property bool isCenter: pos.indexOf("-center") >= 0
    readonly property bool isRight: !isLeft && !isCenter

    anchors {
        top: !pillWin.isBottom
        bottom: pillWin.isBottom
        left: pillWin.isLeft || pillWin.isCenter
        right: pillWin.isRight || pillWin.isCenter
    }

    implicitWidth: pillHost.implicitWidth + Math.round(28 * pillWin.d)
    implicitHeight: pillHost.implicitHeight + Math.round(20 * pillWin.d)

    margins {
        top: !pillWin.isBottom ? Math.round(46 * pillWin.d) : 0
        bottom: pillWin.isBottom ? Math.round(14 * pillWin.d) : 0
        left: pillWin.isLeft ? Math.round(16 * pillWin.d) : 0
        right: pillWin.isRight ? Math.round(16 * pillWin.d) : 0
    }

    mask: Region { item: pillHost }

    PrintPlate {
        id: pillHost
        anchors.verticalCenter: parent.verticalCenter
        anchors.horizontalCenter: pillWin.isCenter ? parent.horizontalCenter : undefined
        anchors.left: pillWin.isLeft ? parent.left : undefined
        anchors.leftMargin: pillWin.isLeft ? Math.round(4 * pillWin.d) : 0
        anchors.right: pillWin.isRight ? parent.right : undefined
        anchors.rightMargin: pillWin.isRight ? Math.round(4 * pillWin.d) : 0

        implicitWidth: Math.min(Math.round(210 * pillWin.d), pillRow.implicitWidth + Math.round(20 * pillWin.d))
        implicitHeight: Math.round((PrinterStyle.isAnsi ? 26 : 32) * pillWin.d)
        radius: PrinterStyle.pillRadius(height)
        lit: pillWin.hasActivity || pillMouse.containsMouse
        color: pillMouse.containsMouse ? PrinterStyle.fillHover : PrinterStyle.surface

        RowLayout {
            id: pillRow
            anchors.centerIn: parent
            width: Math.min(implicitWidth, pillHost.width - Math.round(18 * pillWin.d))
            spacing: Math.round(6 * pillWin.d)

            Rectangle {
                width: Math.round(7 * pillWin.d)
                height: width
                radius: PrinterStyle.pillRadius(width)
                color: pillWin.statusColor
            }

            MaterialSymbol {
                visible: !PrinterStyle.isAnsi
                text: pillWin.hasError
                    ? "print_disabled"
                    : (pillWin.selDisconnected
                        ? (String(pillWin.sel?.connectionKind ?? "") === "usb" ? "usb_off" : "wifi_off")
                        : "print")
                iconSize: Math.round(15 * pillWin.d)
                color: pillWin.hasActivity ? pillWin.statusColor : (pillWin.selDisconnected ? PrinterStyle.muted : PrinterStyle.text)
            }

            StyledText {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: PrinterStyle.say(pillWin.statusLabel)
                color: PrinterStyle.text
                font.family: PrinterStyle.fontMain
                font.pixelSize: PrinterStyle.typeCaption
                font.weight: PrinterStyle.weight(Font.DemiBold)
            }
        }

        MouseArea {
            id: pillMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (!PrinterState.open && pillWin.activeJobs > 0)
                    PrinterState.setPage("queue")
                PrinterState.open = !PrinterState.open
            }
        }
    }
}
