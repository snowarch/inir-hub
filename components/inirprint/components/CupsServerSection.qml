pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

ColumnLayout {
    id: root
    readonly property real d: PrinterStyle.density
    property string hostDraft: PrinterState.ippHost
    property string portDraft: String(PrinterState.ippPort || 631)
    property string newClassName: ""
    property bool showLogs: false

    spacing: Math.round(8 * root.d)

    // System health badges
    Flow {
        Layout.fillWidth: true
        spacing: Math.round(6 * root.d)

        Repeater {
            model: [
                { label: "CUPS", ok: Boolean(PrinterState.health?.cupsRunning) },
                { label: "cups-pk-helper", ok: Boolean(PrinterState.health?.cupsPkHelper) },
                { label: "Avahi / IPP", ok: Boolean(PrinterState.health?.avahiAvailable) },
                { label: "SANE", ok: Boolean(PrinterState.health?.scanimageAvailable || PrinterState.health?.scannerApp) },
                { label: "OCR", ok: Boolean(PrinterState.health?.ocrAvailable) },
                { label: "USB Ink", ok: Boolean(PrinterState.health?.usbInkTool) },
                { label: "Ghostscript", ok: Boolean(PrinterState.health?.pdfCompressAvailable) },
                { label: "notify-send", ok: Boolean(PrinterState.health?.notifyAvailable) },
                { label: "wl-paste", ok: Boolean(PrinterState.health?.wlPasteAvailable) }
            ]
            delegate: PrintPlate {
                required property var modelData
                implicitWidth: hRow.implicitWidth + Math.round(16 * root.d)
                implicitHeight: Math.round(26 * root.d)
                radius: PrinterStyle.pillRadius(height)
                color: modelData.ok ? PrinterStyle.tintFill(PrinterStyle.success) : PrinterStyle.tintFill(PrinterStyle.warning)

                Row {
                    id: hRow
                    anchors.centerIn: parent
                    spacing: Math.round(5 * root.d)
                    MaterialSymbol {
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.ok ? "check_circle" : "error"
                        iconSize: Math.round(14 * root.d)
                        color: modelData.ok ? PrinterStyle.success : PrinterStyle.warning
                    }
                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.label
                        color: PrinterStyle.text
                        font.family: PrinterStyle.fontMain
                        font.pixelSize: PrinterStyle.typeCaption
                        font.weight: PrinterStyle.weight(Font.Medium)
                    }
                }
            }
        }
    }

    // Overlay panel screen placement (Auto, Center, Left, Right, Top, Bottom)
    PrintPlate {
        Layout.fillWidth: true
        implicitHeight: posCol.implicitHeight + Math.round(20 * root.d)
        radius: PrinterStyle.radiusTile
        color: PrinterStyle.formPlate

        ColumnLayout {
            id: posCol
            width: parent.width - Math.round(24 * root.d)
            x: Math.round(12 * root.d)
            y: Math.round(10 * root.d)
            spacing: Math.round(7 * root.d)

            StyledText {
                text: Translation.tr("PANEL POSITION")
                color: PrinterStyle.subtext
                font.family: PrinterStyle.fontLabel
                font.pixelSize: Math.max(9, Math.round(9.5 * root.d))
                font.weight: PrinterStyle.weight(Font.Bold)
                font.letterSpacing: 0.7
            }

            Flow {
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                Repeater {
                    model: [
                        { id: "auto", label: Translation.tr("Auto") },
                        { id: "center", label: Translation.tr("Center") },
                        { id: "left", label: Translation.tr("Left") },
                        { id: "right", label: Translation.tr("Right") },
                        { id: "top", label: Translation.tr("Top") },
                        { id: "bottom", label: Translation.tr("Bottom") }
                    ]
                    delegate: PrintButton {
                        required property var modelData
                        implicitHeight: Math.round(28 * root.d)
                        selected: PrinterState.panelPosition === modelData.id
                        text: modelData.label
                        onClicked: PrinterState.panelPosition = modelData.id
                    }
                }
            }
        }
    }

    // Optional floating bar / status indicator pill (user-toggleable, default OFF)
    PrintSettingRow {
        glyph: "widgets"
        title: Translation.tr("Floating status indicator")
        subtitle: Translation.tr("Show a compact printer status pill on your desktop for quick access")
        checked: PrinterState.barIndicatorEnabled
        onToggled: PrinterState.barIndicatorEnabled = !PrinterState.barIndicatorEnabled
    }

    PrintPlate {
        visible: PrinterState.barIndicatorEnabled
        Layout.fillWidth: true
        implicitHeight: indCol.implicitHeight + Math.round(18 * root.d)
        radius: PrinterStyle.radiusTile
        color: PrinterStyle.fill

        ColumnLayout {
            id: indCol
            width: parent.width - Math.round(22 * root.d)
            x: Math.round(11 * root.d)
            y: Math.round(9 * root.d)
            spacing: Math.round(7 * root.d)

            Flow {
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                Repeater {
                    model: [
                        { id: "top-left", label: Translation.tr("Top left") },
                        { id: "top-center", label: Translation.tr("Top center") },
                        { id: "top-right", label: Translation.tr("Top right") },
                        { id: "bottom-left", label: Translation.tr("Bottom left") },
                        { id: "bottom-center", label: Translation.tr("Bottom center") },
                        { id: "bottom-right", label: Translation.tr("Bottom right") }
                    ]
                    delegate: PrintButton {
                        required property var modelData
                        implicitHeight: Math.round(26 * root.d)
                        selected: PrinterState.barIndicatorPosition === modelData.id
                        text: modelData.label
                        onClicked: PrinterState.barIndicatorPosition = modelData.id
                    }
                }

                PrintButton {
                    implicitHeight: Math.round(26 * root.d)
                    selected: PrinterState.barIndicatorAutoHide
                    text: Translation.tr("Only when active / alert")
                    onClicked: PrinterState.barIndicatorAutoHide = !PrinterState.barIndicatorAutoHide
                }
            }
        }
    }

    // Desktop job & printer alerts toggle
    PrintSettingRow {
        glyph: "notifications"
        title: Translation.tr("Desktop notifications")
        subtitle: Boolean(PrinterState.health?.notifyAvailable)
            ? Translation.tr("Notify when print jobs finish, fail, or a printer needs attention")
            : Translation.tr("Install libnotify (notify-send) to enable desktop alerts")
        checked: Boolean(PrinterState.health?.notifyAvailable) && PrinterState.desktopNotifications
        switchEnabled: Boolean(PrinterState.health?.notifyAvailable)
        onToggled: PrinterState.desktopNotifications = !PrinterState.desktopNotifications
    }

    // Optional packages helper for Arch / Ubuntu / Fedora / NixOS / openSUSE
    PrintPlate {
        id: optCard
        readonly property var missingTools: {
            const h = PrinterState.health ?? ({})
            const hints = h.optionalHints ?? ({})
            const out = []
            if (!h.usbInkTool && hints.usbInk) out.push({ label: Translation.tr("USB ink reader"), cmd: String(hints.usbInk) })
            if (!h.ocrAvailable && hints.ocr) out.push({ label: Translation.tr("PDF OCR (Tesseract)"), cmd: String(hints.ocr) })
            if (!h.pdfCompressAvailable && hints.pdfCompress) out.push({ label: Translation.tr("Compact PDF (Ghostscript)"), cmd: String(hints.pdfCompress) })
            if (!h.cupsPkHelper && hints.pkHelper) out.push({ label: "PolicyKit (cups-pk-helper)", cmd: String(hints.pkHelper) })
            return out
        }
        visible: missingTools.length > 0
        Layout.fillWidth: true
        implicitHeight: optCol.implicitHeight + Math.round(24 * root.d)
        radius: PrinterStyle.radiusCard
        color: PrinterStyle.formPlate

        ColumnLayout {
            id: optCol
            width: parent.width - Math.round(28 * root.d)
            x: Math.round(14 * root.d)
            y: Math.round(12 * root.d)
            spacing: Math.round(6 * root.d)

            StyledText {
                Layout.fillWidth: true
                text: Translation.tr("OPTIONAL PACKAGES (%1)").arg(String(PrinterState.health?.distroPretty || "Linux"))
                color: PrinterStyle.subtext
                font.family: PrinterStyle.fontLabel
                font.pixelSize: Math.max(9, Math.round(9.5 * root.d))
                font.weight: PrinterStyle.weight(Font.Bold)
                font.letterSpacing: 0.7
            }

            Repeater {
                model: optCard.missingTools
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: Math.round(6 * root.d)

                    StyledText {
                        text: modelData.label
                        color: PrinterStyle.text
                        font.family: PrinterStyle.fontMain
                        font.pixelSize: PrinterStyle.typeCaption
                        font.weight: PrinterStyle.weight(Font.Medium)
                    }

                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: modelData.cmd
                        color: PrinterStyle.subtext
                        font.family: PrinterStyle.fontMono
                        font.pixelSize: PrinterStyle.typeCaption
                    }

                    PrintButton {
                        implicitHeight: Math.round(24 * root.d)
                        text: Translation.tr("Copy")
                        onClicked: PrinterState.copyText(modelData.cmd)
                    }
                }
            }
        }
    }

    // Real CUPS Server PolicyKit Switches
    PrintSettingRow {
        glyph: "share"
        title: Translation.tr("Share local printers")
        subtitle: Translation.tr("Publish shared printers connected to this system")
        checked: Boolean(PrinterState.serverSettings?.sharePrinters)
        switchEnabled: Boolean(PrinterState.health?.cupsPkHelper)
        onToggled: PrinterState.saveServerSetting("_share_printers", checked ? "0" : "1")
    }

    PrintSettingRow {
        glyph: "lan"
        title: Translation.tr("Allow LAN access")
        subtitle: Translation.tr("Allow printing from other devices on the local network")
        checked: Boolean(PrinterState.serverSettings?.remoteAny)
        switchEnabled: Boolean(PrinterState.health?.cupsPkHelper)
        onToggled: PrinterState.saveServerSetting("_remote_any", checked ? "0" : "1")
    }

    PrintSettingRow {
        glyph: "admin_panel_settings"
        title: Translation.tr("Remote admin")
        subtitle: Translation.tr("Allow remote CUPS administration over the network")
        checked: Boolean(PrinterState.serverSettings?.remoteAdmin)
        switchEnabled: Boolean(PrinterState.health?.cupsPkHelper)
        onToggled: PrinterState.saveServerSetting("_remote_admin", checked ? "0" : "1")
    }

    PrintSettingRow {
        glyph: "cancel_schedule_send"
        title: Translation.tr("Users cancel any job")
        subtitle: Translation.tr("Allow any local user to cancel jobs owned by others")
        checked: Boolean(PrinterState.serverSettings?.userCancelAny)
        switchEnabled: Boolean(PrinterState.health?.cupsPkHelper)
        onToggled: PrinterState.saveServerSetting("_user_cancel_any", checked ? "0" : "1")
    }

    PrintSettingRow {
        glyph: "bug_report"
        title: Translation.tr("Debug logging")
        subtitle: Translation.tr("Record verbose CUPS diagnostics in system logs")
        checked: Boolean(PrinterState.serverSettings?.debugLogging)
        switchEnabled: Boolean(PrinterState.health?.cupsPkHelper)
        onToggled: PrinterState.saveServerSetting("_debug_logging", checked ? "0" : "1")
    }

    // Printer Classes / Failover Pools (CUPS Classes via PolicyKit)
    PrintPlate {
        Layout.fillWidth: true
        implicitHeight: clsCol.implicitHeight + Math.round(24 * root.d)
        radius: PrinterStyle.radiusCard
        color: PrinterStyle.formPlate

        ColumnLayout {
            id: clsCol
            width: parent.width - Math.round(28 * root.d)
            x: Math.round(14 * root.d)
            y: Math.round(12 * root.d)
            spacing: Math.round(8 * root.d)

            StyledText {
                text: Translation.tr("PRINTER POOLS / CUPS CLASSES")
                color: PrinterStyle.subtext
                font.family: PrinterStyle.fontLabel
                font.pixelSize: Math.max(9, Math.round(9.5 * root.d))
                font.weight: PrinterStyle.weight(Font.Bold)
            }

            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: Translation.tr("Group multiple printers into one shared queue for automatic failover and load balancing.")
                color: PrinterStyle.subtext
                font.family: PrinterStyle.fontMain
                font.pixelSize: PrinterStyle.typeCaption
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                PrintPlate {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(32 * root.d)
                    radius: PrinterStyle.radiusRow
                    color: PrinterStyle.fill

                    TextInput {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(10 * root.d)
                        anchors.rightMargin: Math.round(10 * root.d)
                        verticalAlignment: TextInput.AlignVCenter
                        text: root.newClassName
                        onTextEdited: root.newClassName = text
                        color: PrinterStyle.text
                        font.family: PrinterStyle.fontMono
                        font.pixelSize: PrinterStyle.typeCaption
                        clip: true

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: parent.text.length === 0
                            text: Translation.tr("Pool name (e.g. Office-Pool)")
                            color: PrinterStyle.muted
                            font.family: PrinterStyle.fontMain
                            font.pixelSize: PrinterStyle.typeCaption
                        }
                    }
                }

                PrintButton {
                    implicitHeight: Math.round(32 * root.d)
                    enabled: root.newClassName.trim().length > 0 && PrinterState.selectedPrinter !== null && !PrinterState.busyAction
                    text: Translation.tr("Add active printer")
                    onClicked: {
                        PrinterState.classAddPrinter(root.newClassName.trim(), PrinterState.selectedPrinter.name)
                        root.newClassName = ""
                    }
                }
            }

            ColumnLayout {
                visible: (PrinterState.classes ?? []).length > 0
                Layout.fillWidth: true
                spacing: Math.round(5 * root.d)

                Repeater {
                    model: PrinterState.classes ?? []
                    delegate: PrintPlate {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: Math.round(38 * root.d)
                        radius: PrinterStyle.radiusRow
                        color: PrinterStyle.fill

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(10 * root.d)
                            anchors.rightMargin: Math.round(8 * root.d)
                            spacing: Math.round(8 * root.d)

                            StyledText {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: `${modelData.name}  •  ${(modelData.members ?? []).join(", ")}`
                                color: PrinterStyle.text
                                font.family: PrinterStyle.fontMain
                                font.pixelSize: PrinterStyle.typeCaption
                                font.weight: PrinterStyle.weight(Font.Medium)
                            }

                            PrintIconButton {
                                implicitWidth: Math.round(26 * root.d)
                                implicitHeight: Math.round(26 * root.d)
                                iconSize: Math.round(15 * root.d)
                                materialIcon: "delete"
                                destructive: true
                                Accessible.name: Translation.tr("Delete pool")
                                onClicked: PrinterState.classDelete(String(modelData.name))
                            }
                        }
                    }
                }
            }
        }
    }

    // Remote IPP Server Target + CUPS Web Admin + Logs
    PrintPlate {
        Layout.fillWidth: true
        implicitHeight: srvCol.implicitHeight + Math.round(24 * root.d)
        radius: PrinterStyle.radiusCard
        color: PrinterStyle.formPlate

        ColumnLayout {
            id: srvCol
            width: parent.width - Math.round(28 * root.d)
            x: Math.round(14 * root.d)
            y: Math.round(12 * root.d)
            spacing: Math.round(8 * root.d)

            StyledText {
                text: Translation.tr("IPP SERVER (LEAVE EMPTY FOR LOCAL SOCKET)")
                color: PrinterStyle.subtext
                font.family: PrinterStyle.fontLabel
                font.pixelSize: Math.max(9, Math.round(9.5 * root.d))
                font.weight: PrinterStyle.weight(Font.Bold)
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                PrintPlate {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(32 * root.d)
                    radius: PrinterStyle.radiusRow
                    color: PrinterStyle.fill

                    TextInput {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(10 * root.d)
                        anchors.rightMargin: Math.round(10 * root.d)
                        verticalAlignment: TextInput.AlignVCenter
                        text: root.hostDraft
                        onTextEdited: root.hostDraft = text
                        color: PrinterStyle.text
                        font.family: PrinterStyle.fontMono
                        font.pixelSize: PrinterStyle.typeCaption
                        clip: true

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: parent.text.length === 0
                            text: "localhost (/run/cups/cups.sock)"
                            color: PrinterStyle.muted
                            font.family: PrinterStyle.fontMono
                            font.pixelSize: PrinterStyle.typeCaption
                        }
                    }
                }

                PrintPlate {
                    Layout.preferredWidth: Math.round(68 * root.d)
                    implicitHeight: Math.round(32 * root.d)
                    radius: PrinterStyle.radiusRow
                    color: PrinterStyle.fill

                    TextInput {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(10 * root.d)
                        anchors.rightMargin: Math.round(10 * root.d)
                        verticalAlignment: TextInput.AlignVCenter
                        text: root.portDraft
                        onTextEdited: root.portDraft = text
                        color: PrinterStyle.text
                        font.family: PrinterStyle.fontNumbers
                        font.pixelSize: PrinterStyle.typeCaption
                    }
                }

                PrintButton {
                    implicitHeight: Math.round(32 * root.d)
                    emphasized: true
                    text: Translation.tr("Apply")
                    onClicked: {
                        PrinterState.ippHost = root.hostDraft.trim()
                        const p = parseInt(root.portDraft, 10)
                        PrinterState.ippPort = (isNaN(p) || p <= 0) ? 631 : p
                        PrinterState.refresh()
                        PrinterState.showToast(Translation.tr("IPP server updated"), false)
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                PrintButton {
                    implicitHeight: Math.round(28 * root.d)
                    selected: root.showLogs
                    text: root.showLogs ? Translation.tr("Hide CUPS logs") : Translation.tr("Show CUPS logs")
                    onClicked: {
                        root.showLogs = !root.showLogs
                        if (root.showLogs) PrinterState.loadCupsLogs()
                    }
                }

                PrintButton {
                    implicitHeight: Math.round(28 * root.d)
                    text: Translation.tr("CUPS Admin")
                    onClicked: PrinterState.openCupsAdmin()
                }

                PrintButton {
                    implicitHeight: Math.round(28 * root.d)
                    text: Translation.tr("CUPS Web")
                    onClicked: PrinterState.openCupsWeb()
                }
            }

            PrintPlate {
                visible: root.showLogs
                Layout.fillWidth: true
                implicitHeight: Math.min(Math.round(150 * root.d), logTxt.implicitHeight + Math.round(16 * root.d))
                radius: PrinterStyle.radiusRow
                color: PrinterStyle.fill
                clip: true

                Flickable {
                    anchors.fill: parent
                    anchors.margins: Math.round(8 * root.d)
                    contentWidth: width
                    contentHeight: logTxt.implicitHeight
                    clip: true

                    StyledText {
                        id: logTxt
                        width: parent.width
                        wrapMode: Text.WrapAnywhere
                        text: PrinterState.logsLoading ? Translation.tr("Loading CUPS logs...") : (PrinterState.cupsLogs ?? []).join("\n")
                        color: PrinterStyle.subtext
                        font.family: PrinterStyle.fontMono
                        font.pixelSize: Math.max(8, Math.round(9 * root.d))
                    }
                }
            }
        }
    }
}
