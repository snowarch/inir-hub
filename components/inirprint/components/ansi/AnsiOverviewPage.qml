pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import "../../state"
import ".."

// Faithful tiled ANSi Board overview for iNiRPrint: ASCII printer badge, character-cell ink gauges,
// [!] alerts, ControlsPane-style [x]/[ ] toggles, and key:value quick defaults in nested AnsiPrintFrames.
ColumnLayout {
    id: root

    readonly property real d: PrinterStyle.density
    readonly property var sel: PrinterState.selectedPrinter
    readonly property bool isDisconnected: root.sel ? root.sel.connected === false : false
    readonly property bool isPaused: root.sel ? root.sel.state === "stopped" : false
    readonly property bool accepting: root.sel ? Boolean(root.sel.acceptingJobs) : false
    readonly property bool isDefault: root.sel ? Boolean(root.sel.isDefault) : false
    readonly property bool isShared: root.sel ? Boolean(root.sel.shared) : false
    readonly property var markers: root.sel?.markers ?? []
    property bool showSupplies: false

    spacing: 8

    function stateTint(p: var): color {
        if (!p || p.connected === false) return PrinterStyle.muted
        if (p.state === "processing") return PrinterStyle.accent
        if (p.state === "stopped" || !p.acceptingJobs) return PrinterStyle.warning
        return PrinterStyle.success
    }

    function stateText(p: var): string {
        if (!p) return ""
        if (p.connected === false) return Translation.tr("Disconnected")
        if (p.state === "processing") return Translation.tr("Printing")
        if (p.state === "stopped") return Translation.tr("Paused")
        if (!p.acceptingJobs) return Translation.tr("Rejecting")
        return Translation.tr("Ready")
    }

    // CUPS Offline error frame
    AnsiPrintFrame {
        visible: PrinterState.errorMessage.length > 0
        Layout.fillWidth: true
        title: Translation.tr("CUPS offline")
        focused: true
        lineColor: PrinterStyle.danger
        titleColor: PrinterStyle.danger
        padX: 10
        padY: 8

        ColumnLayout {
            width: parent.width
            spacing: 8

            Text {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: `[!] ${PrinterState.errorMessage}`
                textFormat: Text.PlainText
                color: PrinterStyle.danger
                font.family: PrinterStyle.fontMono
                font.pixelSize: PrinterStyle.typeMeta
                font.weight: Font.Bold
                renderType: Text.NativeRendering
            }

            Row {
                spacing: 6

                PrintButton {
                    emphasized: true
                    text: Translation.tr("Retry")
                    onClicked: PrinterState.refresh()
                }

                PrintButton {
                    text: Translation.tr("Admin & CUPS")
                    onClicked: PrinterState.setPage("admin")
                }
            }
        }
    }

    // Empty state (0 printers configured)
    ColumnLayout {
        visible: PrinterState.errorMessage.length === 0 && !PrinterState.loading && (PrinterState.printers ?? []).length === 0
        Layout.fillWidth: true
        spacing: 8

        AnsiPrintFrame {
            Layout.fillWidth: true
            title: Translation.tr("Printers")
            status: "0"
            padX: 12
            padY: 12

            ColumnLayout {
                width: parent.width
                spacing: 8

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "  ┌──────┐\n┌─┴──────┴─┐\n│  [PRN]   │\n└─┬──────┬─┘\n  └──────┘"
                    textFormat: Text.PlainText
                    color: PrinterStyle.accent
                    font.family: PrinterStyle.fontMono
                    font.pixelSize: PrinterStyle.typeCaption
                    lineHeight: 1.05
                    renderType: Text.NativeRendering
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: PrinterStyle.say(Translation.tr("No printers added yet"))
                    textFormat: Text.PlainText
                    color: PrinterStyle.text
                    font.family: PrinterStyle.fontMono
                    font.pixelSize: PrinterStyle.typeBody
                    font.weight: Font.Bold
                    renderType: Text.NativeRendering
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: PrinterStyle.say(Translation.tr("Connect a USB or network printer with automatic discovery, driverless IPP Everywhere, or a manual IP address."))
                    textFormat: Text.PlainText
                    color: PrinterStyle.subtext
                    font.family: PrinterStyle.fontMono
                    font.pixelSize: PrinterStyle.typeCaption
                    renderType: Text.NativeRendering
                }

                PrintButton {
                    Layout.alignment: Qt.AlignHCenter
                    emphasized: true
                    text: Translation.tr("Connect & add printer")
                    onClicked: PrinterState.setPage("connect")
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            rowSpacing: 8
            columnSpacing: 8

            PrintTile {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                glyph: "document_scanner"
                title: PrinterStyle.say(Translation.tr("Quick scan"))
                subtitle: PrinterState.health?.scannerApp ? `sane · ${PrinterState.health.scannerApp}` : "sane airscan"
                showArrow: true
                onTriggered: PrinterState.setPage("scan")
            }

            PrintTile {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                glyph: "dns"
                title: PrinterStyle.say(Translation.tr("CUPS server"))
                subtitle: PrinterStyle.say(PrinterState.health?.cupsRunning ? Translation.tr("CUPS online") : Translation.tr("CUPS offline"))
                showArrow: true
                onTriggered: PrinterState.setPage("admin")
            }
        }
    }

    // Active Printer Tiled ANSi Board
    ColumnLayout {
        visible: PrinterState.errorMessage.length === 0 && root.sel !== null
        Layout.fillWidth: true
        spacing: 8

        // Primary device frame
        AnsiPrintFrame {
            Layout.fillWidth: true
            title: root.sel ? String(root.sel.info || root.sel.name) : Translation.tr("Printers")
            rawTitle: true
            status: PrinterStyle.say(root.stateText(root.sel))
            focused: root.sel !== null && root.sel.state === "processing"
            lineColor: root.stateTint(root.sel)
            titleColor: root.stateTint(root.sel)
            padX: 10
            padY: 6

            ColumnLayout {
                width: parent.width
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Text {
                        text: root.isDisconnected ? "┌────┐\n│ -- │\n└────┘" : "┌────┐\n│ PR │\n└────┘"
                        textFormat: Text.PlainText
                        color: root.stateTint(root.sel)
                        font.family: PrinterStyle.fontMono
                        font.pixelSize: Math.max(9, PrinterStyle.typeCaption - 1)
                        lineHeight: 1.05
                        renderType: Text.NativeRendering
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: root.sel ? `${root.sel.brand} · ${root.sel.makeModel || root.sel.name}` : ""
                            textFormat: Text.PlainText
                            color: PrinterStyle.text
                            font.family: PrinterStyle.fontMono
                            font.pixelSize: PrinterStyle.typeMeta
                            font.weight: Font.Bold
                            renderType: Text.NativeRendering
                        }

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideMiddle
                            text: root.sel ? String(root.sel.uri ?? "") : ""
                            textFormat: Text.PlainText
                            color: PrinterStyle.muted
                            font.family: PrinterStyle.fontMono
                            font.pixelSize: PrinterStyle.typeCaption
                            renderType: Text.NativeRendering
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: PrinterStyle.border
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: 6

                    PrintButton {
                        emphasized: true
                        text: Translation.tr("Print document")
                        onClicked: PrinterState.setPage("print")
                    }

                    PrintButton {
                        enabled: PrinterState.selectedPrinterReady && !PrinterState.busyAction
                        text: Translation.tr("Print test PDF")
                        onClicked: PrinterState.printTestPage(root.sel.name)
                    }

                    PrintButton {
                        enabled: !PrinterState.busyAction
                        text: Translation.tr("Preview PDF")
                        onClicked: PrinterState.previewTestPdf()
                    }

                    PrintButton {
                        selected: root.showSupplies || root.markers.length > 0
                        text: Translation.tr("Ink & supplies")
                        onClicked: root.showSupplies = !root.showSupplies
                    }

                    PrintButton {
                        visible: !root.isDefault
                        enabled: !PrinterState.busyAction
                        text: Translation.tr("Set default")
                        onClicked: PrinterState.setDefaultPrinter(root.sel.name)
                    }
                }
            }
        }

        // Hardware alerts frame
        AnsiPrintFrame {
            readonly property var alertList: root.sel?.alerts ?? []
            visible: alertList.length > 0 || (root.sel && String(root.sel.stateMessage ?? "").length > 0)
            Layout.fillWidth: true
            title: Translation.tr("Printer alert")
            lineColor: PrinterStyle.warning
            titleColor: PrinterStyle.warning
            padX: 10
            padY: 4

            ColumnLayout {
                width: parent.width
                spacing: 4

                Repeater {
                    model: root.sel?.alerts ?? []
                    delegate: RowLayout {
                        required property var modelData
                        readonly property bool isCrit: String(modelData.severity) === "critical"
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: isCrit ? "[!]" : "[*]"
                            textFormat: Text.PlainText
                            color: isCrit ? PrinterStyle.danger : PrinterStyle.warning
                            font.family: PrinterStyle.fontMono
                            font.pixelSize: PrinterStyle.typeCaption
                            font.weight: Font.Bold
                            renderType: Text.NativeRendering
                        }

                        Text {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: PrinterState.alertText(modelData)
                            textFormat: Text.PlainText
                            color: PrinterStyle.text
                            font.family: PrinterStyle.fontMono
                            font.pixelSize: PrinterStyle.typeCaption
                            renderType: Text.NativeRendering
                        }

                        PrintButton {
                            visible: String(modelData.code) === "paused" && root.isPaused && !root.isDisconnected
                            emphasized: true
                            enabled: !PrinterState.busyAction
                            text: Translation.tr("Resume")
                            onClicked: PrinterState.setPrinterEnabled(root.sel.name, true)
                        }
                    }
                }

                Text {
                    visible: (root.sel?.alerts ?? []).length === 0 && root.sel && String(root.sel.stateMessage ?? "").length > 0
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    text: `[*] ${String(root.sel?.stateMessage ?? "")}`
                    textFormat: Text.PlainText
                    color: PrinterStyle.warning
                    font.family: PrinterStyle.fontMono
                    font.pixelSize: PrinterStyle.typeCaption
                    renderType: Text.NativeRendering
                }
            }
        }

        // Ink & supplies frame (reuses SuppliesCard which renders AnsiPrintGauge in ANSi)
        SuppliesCard {
            printer: root.sel
            expanded: root.showSupplies
        }

        // 2-column Controls + Quick Defaults tiled frames
        GridLayout {
            Layout.fillWidth: true
            columns: width > Math.round(520 * root.d) ? 2 : 1
            rowSpacing: 8
            columnSpacing: 8

            AnsiPrintFrame {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                title: Translation.tr("Options")
                padX: 10
                padY: 4

                ColumnLayout {
                    width: parent.width
                    spacing: 4

                    Repeater {
                        model: [
                            { label: Translation.tr("Printer enabled"), on: !root.isPaused, act: () => PrinterState.setPrinterEnabled(root.sel.name, root.isPaused) },
                            { label: Translation.tr("Accepting jobs"), on: root.accepting, act: () => PrinterState.setAcceptJobs(root.sel.name, !root.accepting) },
                            { label: Translation.tr("Share on local network"), on: root.isShared, act: () => PrinterState.setShared(root.sel.name, !root.isShared) }
                        ]
                        delegate: MouseArea {
                            id: ctrlRow
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: Math.max(24, Math.round(PrinterStyle.typeCaption * 1.9))
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: modelData.act()

                            Rectangle {
                                anchors.fill: parent
                                color: ctrlRow.containsMouse ? PrinterStyle.fillHover : "transparent"
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 4
                                anchors.rightMargin: 4
                                spacing: 8

                                Text {
                                    text: ctrlRow.modelData.on ? "[x]" : "[ ]"
                                    textFormat: Text.PlainText
                                    color: ctrlRow.modelData.on ? PrinterStyle.accent : PrinterStyle.muted
                                    font.family: PrinterStyle.fontMono
                                    font.pixelSize: PrinterStyle.typeCaption
                                    font.weight: ctrlRow.modelData.on ? Font.Bold : Font.Normal
                                    renderType: Text.NativeRendering
                                }

                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: PrinterStyle.say(ctrlRow.modelData.label)
                                    textFormat: Text.PlainText
                                    color: ctrlRow.modelData.on ? PrinterStyle.text : PrinterStyle.subtext
                                    font.family: PrinterStyle.fontMono
                                    font.pixelSize: PrinterStyle.typeCaption
                                    font.weight: ctrlRow.modelData.on ? Font.Bold : Font.Normal
                                    renderType: Text.NativeRendering
                                }
                            }
                        }
                    }
                }
            }

            AnsiPrintFrame {
                visible: PrinterState.paperOption !== null || PrinterState.colorOption !== null || PrinterState.qualityOption !== null || PrinterState.duplexOption !== null
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                title: Translation.tr("QUICK DEFAULTS (CLICK TO CYCLE)")
                padX: 10
                padY: 4

                Flow {
                    width: parent.width
                    spacing: 6

                    PrintButton {
                        visible: PrinterState.paperOption !== null
                        enabled: !PrinterState.busyAction
                        text: `${Translation.tr("Paper")}: ${PrinterState.paperOption?.currentLabel || PrinterState.paperOption?.current || ""}`
                        onClicked: PrinterState.cycleOption(PrinterState.paperOption)
                    }

                    PrintButton {
                        visible: PrinterState.colorOption !== null
                        enabled: !PrinterState.busyAction
                        selected: String(PrinterState.colorOption?.current ?? "").toUpperCase().indexOf("COLOR") >= 0
                        text: `${Translation.tr("Mode")}: ${PrinterState.colorOption?.currentLabel || PrinterState.colorOption?.current || ""}`
                        onClicked: PrinterState.cycleOption(PrinterState.colorOption)
                    }

                    PrintButton {
                        visible: PrinterState.qualityOption !== null
                        enabled: !PrinterState.busyAction
                        text: `${Translation.tr("Quality")}: ${PrinterState.qualityOption?.currentLabel || PrinterState.qualityOption?.current || ""}`
                        onClicked: PrinterState.cycleOption(PrinterState.qualityOption)
                    }

                    PrintButton {
                        visible: PrinterState.duplexOption !== null
                        enabled: !PrinterState.busyAction
                        text: `${Translation.tr("Duplex")}: ${PrinterState.duplexOption?.currentLabel || PrinterState.duplexOption?.current || ""}`
                        onClicked: PrinterState.cycleOption(PrinterState.duplexOption)
                    }
                }
            }
        }
    }
}
