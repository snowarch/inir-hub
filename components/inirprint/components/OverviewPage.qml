pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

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

    spacing: Math.round(12 * root.d)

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

    // CUPS Offline error banner
    PrintPlate {
        visible: PrinterState.errorMessage.length > 0
        Layout.fillWidth: true
        implicitHeight: errCol.implicitHeight + Math.round(32 * root.d)
        radius: PrinterStyle.radiusCard
        color: PrinterStyle.tintFill(PrinterStyle.danger)

        ColumnLayout {
            id: errCol
            anchors.centerIn: parent
            width: parent.width - Math.round(32 * root.d)
            spacing: Math.round(10 * root.d)

            MaterialSymbol {
                Layout.alignment: Qt.AlignHCenter
                text: "print_disabled"
                iconSize: Math.round(32 * root.d)
                color: PrinterStyle.danger
            }

            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: PrinterState.errorMessage
                color: PrinterStyle.text
                font.family: PrinterStyle.fontMain
                font.pixelSize: PrinterStyle.typeBody
                font.weight: PrinterStyle.weight(Font.DemiBold)
            }

            Row {
                Layout.alignment: Qt.AlignHCenter
                spacing: Math.round(8 * root.d)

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

    // Polished Empty Onboarding State (0 printers configured)
    ColumnLayout {
        visible: PrinterState.errorMessage.length === 0 && !PrinterState.loading && (PrinterState.printers ?? []).length === 0
        Layout.fillWidth: true
        spacing: Math.round(12 * root.d)

        PrintPlate {
            Layout.fillWidth: true
            implicitHeight: heroEmpty.implicitHeight + Math.round(40 * root.d)
            radius: PrinterStyle.radiusCard
            color: PrinterStyle.formPlate

            ColumnLayout {
                id: heroEmpty
                anchors.centerIn: parent
                width: parent.width - Math.round(48 * root.d)
                spacing: Math.round(10 * root.d)

                PrintSquircle {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: Math.round(52 * root.d)
                    Layout.preferredHeight: Math.round(52 * root.d)
                    glyph: "print"
                    tint: PrinterStyle.accent
                }

                StyledText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: Translation.tr("No printers added yet")
                    color: PrinterStyle.text
                    font.family: PrinterStyle.fontTitle
                    font.pixelSize: Math.round(16 * root.d)
                    font.weight: PrinterStyle.weight(Font.Bold)
                }

                StyledText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: Translation.tr("Connect a USB or network printer with automatic discovery, driverless IPP Everywhere, or a manual IP address.")
                    color: PrinterStyle.subtext
                    font.family: PrinterStyle.fontMain
                    font.pixelSize: PrinterStyle.typeMeta
                }

                PrintButton {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: Math.round(4 * root.d)
                    implicitHeight: Math.round(36 * root.d)
                    emphasized: true
                    text: Translation.tr("Connect & add printer")
                    onClicked: PrinterState.setPage("connect")
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            rowSpacing: Math.round(8 * root.d)
            columnSpacing: Math.round(8 * root.d)

            PrintTile {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                glyph: "document_scanner"
                title: Translation.tr("Quick scan")
                subtitle: PrinterState.health?.scannerApp ? `SANE • ${PrinterState.health.scannerApp}` : "SANE AirScan"
                showArrow: true
                onTriggered: PrinterState.setPage("scan")
            }

            PrintTile {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                glyph: "dns"
                title: Translation.tr("CUPS server")
                subtitle: PrinterState.health?.cupsRunning ? Translation.tr("CUPS online") : Translation.tr("CUPS offline")
                showArrow: true
                onTriggered: PrinterState.setPage("admin")
            }
        }
    }

    // Active Printer Workspace
    ColumnLayout {
        visible: PrinterState.errorMessage.length === 0 && root.sel !== null
        Layout.fillWidth: true
        spacing: Math.round(12 * root.d)

        // Device Hero Card
        PrintPlate {
            Layout.fillWidth: true
            implicitHeight: heroCol.implicitHeight + Math.round(28 * root.d)
            radius: PrinterStyle.radiusCard
            color: PrinterStyle.formPlate

            ColumnLayout {
                id: heroCol
                width: parent.width - Math.round(28 * root.d)
                x: Math.round(14 * root.d)
                y: Math.round(14 * root.d)
                spacing: Math.round(10 * root.d)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(12 * root.d)

                    PrintSquircle {
                        Layout.preferredWidth: Math.round(46 * root.d)
                        Layout.preferredHeight: Math.round(46 * root.d)
                        glyph: root.isDisconnected
                            ? (String(root.sel?.connectionKind ?? "") === "usb" ? "usb_off" : "wifi_off")
                            : (root.isPaused ? "print_disabled" : "print")
                        tint: root.stateTint(root.sel)
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(3 * root.d)

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Math.round(6 * root.d)

                            StyledText {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: root.sel ? (root.sel.info || root.sel.name) : ""
                                color: PrinterStyle.text
                                font.family: PrinterStyle.fontTitle
                                font.pixelSize: Math.round(16 * root.d)
                                font.weight: PrinterStyle.weight(Font.Bold)
                            }

                            PrintPlate {
                                implicitWidth: stLbl.implicitWidth + Math.round(16 * root.d)
                                implicitHeight: Math.round(22 * root.d)
                                radius: PrinterStyle.pillRadius(height)
                                lit: true
                                color: PrinterStyle.tintFill(root.stateTint(root.sel))

                                StyledText {
                                    id: stLbl
                                    anchors.centerIn: parent
                                    text: root.stateText(root.sel)
                                    color: root.stateTint(root.sel)
                                    font.family: PrinterStyle.fontMain
                                    font.pixelSize: Math.max(9.5, Math.round(10.5 * root.d))
                                    font.weight: PrinterStyle.weight(Font.Bold)
                                }
                            }
                        }

                        StyledText {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: root.sel ? `${root.sel.brand} • ${root.sel.makeModel || root.sel.name}` : ""
                            color: PrinterStyle.subtext
                            font.family: PrinterStyle.fontMain
                            font.pixelSize: PrinterStyle.typeCaption
                        }

                        StyledText {
                            Layout.fillWidth: true
                            elide: Text.ElideMiddle
                            text: root.sel ? String(root.sel.uri ?? "") : ""
                            color: PrinterStyle.muted
                            font.family: PrinterStyle.fontMono
                            font.pixelSize: Math.max(9, Math.round(10 * root.d))
                        }
                    }
                }

                // Ink & supplies card (auto-shown when real sensors exist, or toggled via "Ink & supplies")
                SuppliesCard {
                    printer: root.sel
                    expanded: root.showSupplies
                }

                // Structured printer alerts (out of paper, paper jam, low/empty ink, cover open, waste ink, offline, paused)
                ColumnLayout {
                    readonly property var alertList: root.sel?.alerts ?? []
                    visible: alertList.length > 0
                    Layout.fillWidth: true
                    spacing: Math.round(5 * root.d)

                    Repeater {
                        model: parent.alertList
                        delegate: PrintPlate {
                            required property var modelData
                            readonly property bool isCrit: String(modelData.severity) === "critical"
                            readonly property color tint: isCrit ? PrinterStyle.danger : PrinterStyle.warning
                            Layout.fillWidth: true
                            implicitHeight: aRow.implicitHeight + Math.round(14 * root.d)
                            radius: PrinterStyle.radiusTile
                            color: PrinterStyle.tintFill(tint)

                            RowLayout {
                                id: aRow
                                width: parent.width - Math.round(20 * root.d)
                                x: Math.round(10 * root.d)
                                y: Math.round(7 * root.d)
                                spacing: Math.round(8 * root.d)

                                MaterialSymbol {
                                    text: PrinterState.alertIcon(String(modelData.code ?? ""))
                                    iconSize: Math.round(16 * root.d)
                                    color: tint
                                }

                                StyledText {
                                    Layout.fillWidth: true
                                    wrapMode: Text.WordWrap
                                    text: PrinterState.alertText(modelData)
                                    color: PrinterStyle.text
                                    font.family: PrinterStyle.fontMain
                                    font.pixelSize: PrinterStyle.typeCaption
                                    font.weight: PrinterStyle.weight(Font.Medium)
                                }

                                PrintButton {
                                    visible: String(modelData.code) === "paused" && root.isPaused && !root.isDisconnected
                                    implicitHeight: Math.round(26 * root.d)
                                    emphasized: true
                                    enabled: !PrinterState.busyAction
                                    text: Translation.tr("Resume")
                                    onClicked: PrinterState.setPrinterEnabled(root.sel.name, true)
                                }
                            }
                        }
                    }
                }

                // Fallback CUPS custom message if no structured alert covered it
                PrintPlate {
                    visible: (root.sel?.alerts ?? []).length === 0 && root.sel && String(root.sel.stateMessage ?? "").length > 0
                    Layout.fillWidth: true
                    implicitHeight: msgRow.implicitHeight + Math.round(14 * root.d)
                    radius: PrinterStyle.radiusTile
                    color: PrinterStyle.tintFill(PrinterStyle.warning)

                    RowLayout {
                        id: msgRow
                        width: parent.width - Math.round(20 * root.d)
                        x: Math.round(10 * root.d)
                        y: Math.round(7 * root.d)
                        spacing: Math.round(8 * root.d)

                        MaterialSymbol {
                            text: "warning"
                            iconSize: Math.round(16 * root.d)
                            color: PrinterStyle.warning
                        }

                        StyledText {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: String(root.sel?.stateMessage ?? "")
                            color: PrinterStyle.text
                            font.family: PrinterStyle.fontMain
                            font.pixelSize: PrinterStyle.typeCaption
                            font.weight: PrinterStyle.weight(Font.Medium)
                        }
                    }
                }

                // Hairline divider + 1-Click Primary Actions (Print file, Print test PDF, Preview PDF, Set default)
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: PrinterStyle.hairline
                    opacity: 0.65
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: Math.round(6 * root.d)

                    PrintButton {
                        glyph: "upload_file"
                        implicitHeight: Math.round(32 * root.d)
                        emphasized: true
                        text: Translation.tr("Print document")
                        onClicked: PrinterState.setPage("print")
                    }

                    PrintButton {
                        glyph: "fact_check"
                        implicitHeight: Math.round(32 * root.d)
                        enabled: PrinterState.selectedPrinterReady && !PrinterState.busyAction
                        text: Translation.tr("Print test PDF")
                        onClicked: PrinterState.printTestPage(root.sel.name)
                    }

                    PrintButton {
                        glyph: "visibility"
                        implicitHeight: Math.round(32 * root.d)
                        enabled: !PrinterState.busyAction
                        text: Translation.tr("Preview PDF")
                        onClicked: PrinterState.previewTestPdf()
                    }

                    PrintButton {
                        glyph: "water_drop"
                        implicitHeight: Math.round(32 * root.d)
                        selected: root.showSupplies || root.markers.length > 0
                        text: Translation.tr("Ink & supplies")
                        onClicked: root.showSupplies = !root.showSupplies
                    }

                    PrintButton {
                        visible: !root.isDefault
                        glyph: "star"
                        implicitHeight: Math.round(32 * root.d)
                        enabled: !PrinterState.busyAction
                        text: Translation.tr("Set default")
                        onClicked: PrinterState.setDefaultPrinter(root.sel.name)
                    }
                }
            }
        }

        // Quick Controls with real animated switches
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Math.round(6 * root.d)

            PrintSettingRow {
                glyph: root.isDisconnected
                    ? (String(root.sel?.connectionKind ?? "") === "usb" ? "usb_off" : "wifi_off")
                    : (root.isPaused ? "pause_circle" : "check_circle")
                title: Translation.tr("Printer enabled")
                subtitle: root.isDisconnected
                    ? (root.isPaused
                        ? Translation.tr("Paused — printer is currently disconnected")
                        : Translation.tr("Queue enabled — printer is currently disconnected"))
                    : (root.isPaused ? Translation.tr("Paused — resume to process jobs") : Translation.tr("Active and ready to print"))
                checked: !root.isPaused
                onToggled: PrinterState.setPrinterEnabled(root.sel.name, root.isPaused)
            }

            PrintSettingRow {
                glyph: "inbox"
                title: Translation.tr("Accepting jobs")
                subtitle: root.accepting ? Translation.tr("New documents can enter the queue") : Translation.tr("Rejecting incoming print jobs")
                checked: root.accepting
                onToggled: PrinterState.setAcceptJobs(root.sel.name, !root.accepting)
            }

            PrintSettingRow {
                glyph: "share"
                title: Translation.tr("Share on local network")
                subtitle: root.isShared ? Translation.tr("Visible to other devices on LAN") : Translation.tr("Local computer only")
                checked: root.isShared
                onToggled: PrinterState.setShared(root.sel.name, !root.isShared)
            }
        }

        // 1-Click Quick Defaults Strip
        PrintPlate {
            visible: PrinterState.paperOption !== null || PrinterState.colorOption !== null || PrinterState.qualityOption !== null
            Layout.fillWidth: true
            implicitHeight: defCol.implicitHeight + Math.round(18 * root.d)
            radius: PrinterStyle.radiusTile
            color: PrinterStyle.fill

            ColumnLayout {
                id: defCol
                width: parent.width - Math.round(20 * root.d)
                x: Math.round(10 * root.d)
                y: Math.round(9 * root.d)
                spacing: Math.round(6 * root.d)

                StyledText {
                    text: Translation.tr("QUICK DEFAULTS (CLICK TO CYCLE)")
                    color: PrinterStyle.subtext
                    font.family: PrinterStyle.fontLabel
                    font.pixelSize: Math.max(9, Math.round(9.5 * root.d))
                    font.weight: PrinterStyle.weight(Font.Bold)
                    font.letterSpacing: 0.7
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: Math.round(6 * root.d)

                    PrintButton {
                        visible: PrinterState.paperOption !== null
                        implicitHeight: Math.round(28 * root.d)
                        enabled: !PrinterState.busyAction
                        text: `${Translation.tr("Paper")}: ${PrinterState.paperOption?.currentLabel || PrinterState.paperOption?.current || ""}`
                        onClicked: PrinterState.cycleOption(PrinterState.paperOption)
                    }

                    PrintButton {
                        visible: PrinterState.colorOption !== null
                        implicitHeight: Math.round(28 * root.d)
                        enabled: !PrinterState.busyAction
                        selected: String(PrinterState.colorOption?.current ?? "").toUpperCase().indexOf("COLOR") >= 0
                        text: `${Translation.tr("Mode")}: ${PrinterState.colorOption?.currentLabel || PrinterState.colorOption?.current || ""}`
                        onClicked: PrinterState.cycleOption(PrinterState.colorOption)
                    }

                    PrintButton {
                        visible: PrinterState.qualityOption !== null
                        implicitHeight: Math.round(28 * root.d)
                        enabled: !PrinterState.busyAction
                        text: `${Translation.tr("Quality")}: ${PrinterState.qualityOption?.currentLabel || PrinterState.qualityOption?.current || ""}`
                        onClicked: PrinterState.cycleOption(PrinterState.qualityOption)
                    }

                    PrintButton {
                        visible: PrinterState.duplexOption !== null
                        implicitHeight: Math.round(28 * root.d)
                        enabled: !PrinterState.busyAction
                        text: `${Translation.tr("Duplex")}: ${PrinterState.duplexOption?.currentLabel || PrinterState.duplexOption?.current || ""}`
                        onClicked: PrinterState.cycleOption(PrinterState.duplexOption)
                    }
                }
            }
        }

        // Spacious NTile-style navigation shortcuts
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            rowSpacing: Math.round(8 * root.d)
            columnSpacing: Math.round(8 * root.d)

            PrintTile {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                glyph: "upload_file"
                title: Translation.tr("Print document")
                subtitle: Translation.tr("PDF, image, or clipboard")
                showArrow: true
                onTriggered: PrinterState.setPage("print")
            }

            PrintTile {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                glyph: "tune"
                title: Translation.tr("Print options")
                subtitle: Translation.tr("Paper, quality & color tuning")
                showArrow: true
                onTriggered: PrinterState.setPage("options")
            }

            PrintTile {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                glyph: "admin_panel_settings"
                title: Translation.tr("Administration")
                subtitle: Translation.tr("URI, banners, access & CUPS")
                showArrow: true
                onTriggered: PrinterState.setPage("admin")
            }

            PrintTile {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                glyph: "document_scanner"
                title: Translation.tr("Quick scan")
                subtitle: PrinterState.health?.scannerApp ? `SANE • ${PrinterState.health.scannerApp}` : "SANE AirScan"
                showArrow: true
                onTriggered: PrinterState.setPage("scan")
            }
        }
    }
}
