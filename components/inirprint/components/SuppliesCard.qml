pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

PrintPlate {
    id: root
    required property var printer
    property bool expanded: false

    readonly property real d: PrinterStyle.density
    readonly property var markers: root.printer?.markers ?? []
    readonly property string webUrl: String(root.printer?.webUrl ?? "")
    readonly property string inkSrc: String(root.printer?.inkSource ?? "")
    readonly property int pageCount: Number(root.printer?.pageCount ?? 0)
    readonly property bool isUsb: String(root.printer?.connectionKind ?? "") === "usb"
    readonly property bool isDisconnected: root.printer ? root.printer.connected === false : false
    readonly property string usbHint: String(PrinterState.health?.optionalHints?.usbInk ?? "")

    visible: root.printer !== null && (root.markers.length > 0 || root.expanded)
    Layout.fillWidth: true
    implicitHeight: supCol.implicitHeight + Math.round(20 * root.d)
    radius: PrinterStyle.radiusTile
    color: PrinterStyle.fill

    ColumnLayout {
        id: supCol
        width: parent.width - Math.round(22 * root.d)
        x: Math.round(11 * root.d)
        y: Math.round(10 * root.d)
        spacing: Math.round(7 * root.d)

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(6 * root.d)

            MaterialSymbol {
                text: "water_drop"
                iconSize: Math.round(15 * root.d)
                color: PrinterStyle.accent
            }

            StyledText {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: {
                    const base = root.inkSrc.length > 0
                        ? `${Translation.tr("INK & SUPPLIES")} (${root.inkSrc.toUpperCase()})`
                        : Translation.tr("INK & SUPPLIES")
                    return root.pageCount > 0 ? `${base} • ${Translation.tr("%1 pages printed").arg(root.pageCount)}` : base
                }
                color: PrinterStyle.subtext
                font.family: PrinterStyle.fontLabel
                font.pixelSize: Math.max(9, Math.round(9.5 * root.d))
                font.weight: PrinterStyle.weight(Font.Bold)
                font.letterSpacing: 0.7
            }

            PrintButton {
                glyph: "refresh"
                implicitHeight: Math.round(26 * root.d)
                enabled: !root.isDisconnected && !PrinterState.busyAction
                text: Translation.tr("Check ink")
                onClicked: PrinterState.checkInkLevels(root.printer.name)
            }

            PrintButton {
                visible: root.webUrl.length > 0
                glyph: "open_in_new"
                implicitHeight: Math.round(26 * root.d)
                text: Translation.tr("Printer Web UI")
                onClicked: PrinterState.openUrl(root.webUrl)
            }
        }

        // Real measured ink/toner gauges
        ColumnLayout {
            visible: root.markers.length > 0
            Layout.fillWidth: true
            spacing: Math.round(5 * root.d)

                Repeater {
                    model: root.markers
                    delegate: RowLayout {
                        required property var modelData
                        readonly property int rawLvl: Number(modelData.level ?? -1)
                        readonly property bool isOkOnly: rawLvl === -3 || String(modelData.status ?? "") === "ok"
                        readonly property int lvl: Math.max(0, Math.min(100, rawLvl))
                        readonly property bool isWaste: String(modelData.type ?? "").indexOf("waste") >= 0
                        readonly property bool isAlert: !isOkOnly && (isWaste ? lvl >= 85 : lvl <= Number(modelData.lowLevel ?? 15))
                        readonly property color barColor: {
                            const raw = String(modelData.color ?? "")
                            if (raw.startsWith("#") && (raw.length === 7 || raw.length === 9)) return raw
                            return isAlert ? PrinterStyle.danger : PrinterStyle.accentFill
                        }
                        Layout.fillWidth: true
                        spacing: Math.round(8 * root.d)

                        StyledText {
                            Layout.preferredWidth: Math.round(92 * root.d)
                            elide: Text.ElideRight
                            text: String(modelData.name ?? "")
                            color: isAlert ? PrinterStyle.danger : PrinterStyle.subtext
                            font.family: PrinterStyle.fontMain
                            font.pixelSize: PrinterStyle.typeCaption
                            font.weight: PrinterStyle.weight(isAlert ? Font.Bold : Font.Normal)
                        }
                        Row {
                            id: ansiMeter
                            visible: PrinterStyle.isAnsi
                            Layout.fillWidth: true
                            readonly property int cells: Math.max(8, Math.min(24, Math.floor(width / Math.max(6, PrinterStyle.typeCaption * 0.62))))
                            readonly property int lit: isOkOnly ? ansiMeter.cells : Math.round((lvl / 100.0) * ansiMeter.cells)
                            spacing: 0

                            Text {
                                text: "█".repeat(ansiMeter.lit)
                                textFormat: Text.PlainText
                                color: isOkOnly ? PrinterStyle.success : barColor
                                font.family: PrinterStyle.fontMono
                                font.pixelSize: PrinterStyle.typeCaption
                                renderType: Text.NativeRendering
                            }
                            Text {
                                text: "░".repeat(Math.max(0, ansiMeter.cells - ansiMeter.lit))
                                textFormat: Text.PlainText
                                color: PrinterStyle.border
                                font.family: PrinterStyle.fontMono
                                font.pixelSize: PrinterStyle.typeCaption
                                renderType: Text.NativeRendering
                            }
                        }
                        Rectangle {
                            visible: !PrinterStyle.isAnsi
                            Layout.fillWidth: true
                            implicitHeight: Math.round(6 * root.d)
                            radius: height / 2
                            color: PrinterStyle.fillQuiet
                            Rectangle {
                                width: isOkOnly ? parent.width : (parent.width * (lvl / 100.0))
                                height: parent.height
                                radius: parent.radius
                                opacity: isOkOnly ? 0.45 : 1.0
                                color: isOkOnly ? PrinterStyle.success : barColor
                            }
                        }
                        StyledText {
                            Layout.preferredWidth: Math.round(36 * root.d)
                            horizontalAlignment: Text.AlignRight
                            text: isOkOnly ? "OK" : `${lvl}%`
                            color: isOkOnly ? PrinterStyle.success : (isAlert ? PrinterStyle.danger : PrinterStyle.subtext)
                            font.family: PrinterStyle.fontNumbers
                            font.pixelSize: PrinterStyle.typeCaption
                            font.weight: PrinterStyle.weight(Font.DemiBold)
                        }
                    }
                }
        }

        // Honest empty state when printer has no electronic ink level sensors
        ColumnLayout {
            visible: root.markers.length === 0
            Layout.fillWidth: true
            spacing: Math.round(6 * root.d)

            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: root.isDisconnected
                    ? Translation.tr("Printer is currently disconnected — reconnect via USB or network to read ink levels and telemetry.")
                    : Translation.tr("No electronic ink sensor detected on this printer (refillable tank models like EcoTank/MegaTank/Smart Tank are checked visually on the front tanks).")
                color: PrinterStyle.subtext
                font.family: PrinterStyle.fontMain
                font.pixelSize: PrinterStyle.typeCaption
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                PrintButton {
                    glyph: "palette"
                    implicitHeight: Math.round(28 * root.d)
                    enabled: PrinterState.selectedPrinterReady && !PrinterState.busyAction
                    text: Translation.tr("Nozzle check")
                    onClicked: PrinterState.printNozzleCheck(root.printer.name)
                }

                PrintButton {
                    visible: root.isUsb && !Boolean(PrinterState.health?.usbInkTool) && root.usbHint.length > 0
                    glyph: "content_copy"
                    implicitHeight: Math.round(28 * root.d)
                    text: Translation.tr("Copy USB ink tool")
                    onClicked: PrinterState.copyText(root.usbHint)
                }
            }
        }
    }
}
