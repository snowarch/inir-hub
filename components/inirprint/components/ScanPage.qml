pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

ColumnLayout {
    id: root
    readonly property real d: PrinterStyle.density
    property string dpi: "150"
    property string scanMode: "Color"
    property string fmt: "pdf"
    property string paper: "full"
    property string sourceMode: "auto"
    readonly property string selectedDevice: PrinterState.selectedScannerDevice
    property int brightness: 0
    property int contrast: 0
    property bool showToneControls: false

    function syncCaps(): void {
        const c = PrinterState.scannerCaps
        if (!c) return
        const resList = c.resolutions ?? []
        if (resList.length > 0 && resList.indexOf(root.dpi) < 0)
            root.dpi = String(resList.indexOf("150") >= 0 ? "150" : (resList.indexOf("300") >= 0 ? "300" : resList[0]))
        const modeList = c.modes ?? []
        if (modeList.length > 0 && modeList.indexOf(root.scanMode) < 0)
            root.scanMode = String(modeList[0])
        const srcList = c.sources ?? []
        if (root.sourceMode !== "auto" && srcList.length > 0 && srcList.indexOf(root.sourceMode) < 0)
            root.sourceMode = "auto"
    }

    Component.onCompleted: root.syncCaps()

    Connections {
        target: PrinterState
        function onScannerCapsChanged(): void { root.syncCaps() }
    }

    readonly property int batchCount: (PrinterState.batchScanPages ?? []).length
    readonly property var caps: PrinterState.scannerCaps
    readonly property var dpiChoices: (root.caps && (root.caps.resolutions ?? []).length > 0)
        ? root.caps.resolutions
        : ["75", "150", "300", "600"]
    readonly property var modeChoices: {
        const raw = (root.caps && (root.caps.modes ?? []).length > 0) ? root.caps.modes : ["Color", "Gray", "Lineart"]
        return raw.map(m => {
            const s = String(m)
            const low = s.toLowerCase()
            const lbl = low.indexOf("color") >= 0 ? Translation.tr("Color")
                : (low.indexOf("gray") >= 0 || low.indexOf("grey") >= 0 ? Translation.tr("Grayscale")
                : (low === "lineart" || low === "monochrome" || low.indexOf("black") >= 0 ? Translation.tr("B&W") : s))
            return { id: s, label: lbl }
        })
    }
    readonly property var sourceChoices: {
        const out = [{ id: "auto", label: Translation.tr("Auto source") }]
        const raw = (root.caps && (root.caps.sources ?? []).length > 0) ? root.caps.sources : ["Flatbed", "ADF"]
        for (const s of raw) {
            const v = String(s)
            out.push({ id: v, label: v === "Flatbed" ? Translation.tr("Flatbed") : v })
        }
        return out
    }
    readonly property bool hasToneSupport: Boolean(root.caps?.brightness?.supported || root.caps?.contrast?.supported)
    readonly property bool canScanNow: Boolean(PrinterState.health?.scanimageAvailable) && !PrinterState.scanningNow && !PrinterState.previewingScan && !PrinterState.scanningDevices

    spacing: Math.round(9 * root.d)

    // Scanner Discovery Card
    PrintPlate {
        Layout.fillWidth: true
        implicitHeight: devCol.implicitHeight + Math.round(24 * root.d)
        radius: PrinterStyle.radiusCard
        color: PrinterStyle.formPlate

        ColumnLayout {
            id: devCol
            width: parent.width - Math.round(28 * root.d)
            x: Math.round(14 * root.d)
            y: Math.round(12 * root.d)
            spacing: Math.round(8 * root.d)

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                StyledText {
                    Layout.fillWidth: true
                    text: Translation.tr("DETECTED SCANNERS (SANE)")
                    color: PrinterStyle.subtext
                    font.family: PrinterStyle.fontLabel
                    font.pixelSize: Math.max(9, Math.round(9.5 * root.d))
                    font.weight: PrinterStyle.weight(Font.Bold)
                    font.letterSpacing: 0.7
                }

                PrintButton {
                    visible: Boolean(PrinterState.health?.scansDir)
                    glyph: "folder_open"
                    implicitHeight: Math.round(28 * root.d)
                    text: Translation.tr("Scans folder")
                    onClicked: PrinterState.openPath(String(PrinterState.health.scansDir))
                }

                PrintButton {
                    glyph: "refresh"
                    implicitHeight: Math.round(28 * root.d)
                    enabled: !PrinterState.scanningDevices
                    text: PrinterState.scanningDevices ? Translation.tr("Checking...") : Translation.tr("Detect scanners")
                    onClicked: PrinterState.detectScanners()
                }
            }

            StyledText {
                visible: (PrinterState.scanners ?? []).length === 0
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: PrinterState.scanningDevices
                    ? Translation.tr("Searching USB and network SANE scanners (may take ~10s)...")
                    : Translation.tr("No SANE scanner listed yet. Power on your scanner and tap Detect scanners, or launch the scanner app.")
                color: PrinterStyle.subtext
                font.family: PrinterStyle.fontMain
                font.pixelSize: PrinterStyle.typeCaption
            }

            ColumnLayout {
                visible: (PrinterState.scanners ?? []).length > 0
                Layout.fillWidth: true
                spacing: Math.round(5 * root.d)

                Repeater {
                    model: PrinterState.scanners ?? []
                    delegate: PrintPlate {
                        required property var modelData
                        readonly property bool picked: root.selectedDevice === String(modelData.device)
                        Layout.fillWidth: true
                        implicitHeight: Math.round(34 * root.d)
                        radius: PrinterStyle.radiusRow
                        lit: picked
                        color: picked
                            ? (PrinterStyle.isNihil ? PrinterStyle.accentFill : PrinterStyle.tintFill(PrinterStyle.accent))
                            : (scMouse.containsMouse ? PrinterStyle.fillHover : PrinterStyle.fill)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(10 * root.d)
                            anchors.rightMargin: Math.round(10 * root.d)
                            spacing: Math.round(8 * root.d)

                            MaterialSymbol {
                                text: modelData.connectionKind === "usb" ? "usb" : "wifi"
                                iconSize: Math.round(16 * root.d)
                                color: picked && PrinterStyle.isNihil ? PrinterStyle.inkOnAccentFill : PrinterStyle.accent
                            }

                            StyledText {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: String(modelData.name)
                                color: picked && PrinterStyle.isNihil ? PrinterStyle.inkOnAccentFill : PrinterStyle.text
                                font.family: PrinterStyle.fontMain
                                font.pixelSize: PrinterStyle.typeCaption
                                font.weight: PrinterStyle.weight(picked ? Font.Bold : Font.Medium)
                            }

                            StyledText {
                                visible: Boolean(modelData.tag)
                                text: String(modelData.tag ?? "")
                                color: picked && PrinterStyle.isNihil ? PrinterStyle.inkOnAccentFill : PrinterStyle.subtext
                                font.family: PrinterStyle.fontMain
                                font.pixelSize: Math.max(8.5, Math.round(9.5 * root.d))
                                font.weight: PrinterStyle.weight(Font.DemiBold)
                            }
                        }

                        MouseArea {
                            id: scMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                PrinterState.selectedScannerDevice = String(modelData.device)
                                PrinterState.loadScannerCaps(String(modelData.device))
                            }
                        }
                    }
                }
            }

            RowLayout {
                visible: root.caps !== null && (root.caps.maxWidthMm > 0 || (root.caps.resolutions ?? []).length > 0)
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                MaterialSymbol {
                    text: "tune"
                    iconSize: Math.round(14 * root.d)
                    color: PrinterStyle.accent
                }

                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: root.caps && root.caps.maxWidthMm > 0
                        ? Translation.tr("Hardware capabilities detected (%1×%2 mm)").arg(Math.round(root.caps.maxWidthMm)).arg(Math.round(root.caps.maxHeightMm))
                        : Translation.tr("Hardware capabilities loaded from scanner")
                    color: PrinterStyle.subtext
                    font.family: PrinterStyle.fontMain
                    font.pixelSize: PrinterStyle.typeCaption
                }
            }
        }
    }

    // Complete Scan Options Card
    PrintPlate {
        Layout.fillWidth: true
        implicitHeight: setCol.implicitHeight + Math.round(28 * root.d)
        radius: PrinterStyle.radiusCard
        color: PrinterStyle.formPlate

        ColumnLayout {
            id: setCol
            width: parent.width - Math.round(28 * root.d)
            x: Math.round(14 * root.d)
            y: Math.round(14 * root.d)
            spacing: Math.round(10 * root.d)

            StyledText {
                text: Translation.tr("FORMAT & RESOLUTION")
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
                    model: ["pdf", "png", "jpeg", "tiff"]
                    delegate: PrintButton {
                        required property string modelData
                        implicitHeight: Math.round(30 * root.d)
                        selected: root.fmt === modelData
                        text: modelData.toUpperCase()
                        onClicked: root.fmt = modelData
                    }
                }

                Repeater {
                    model: root.dpiChoices
                    delegate: PrintButton {
                        required property string modelData
                        implicitHeight: Math.round(30 * root.d)
                        selected: root.dpi === modelData
                        text: `${modelData} DPI`
                        onClicked: root.dpi = modelData
                    }
                }
            }

            StyledText {
                text: Translation.tr("COLOR, PAPER AREA & SOURCE")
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
                    model: root.modeChoices
                    delegate: PrintButton {
                        required property var modelData
                        implicitHeight: Math.round(28 * root.d)
                        selected: root.scanMode === modelData.id
                        text: modelData.label
                        onClicked: root.scanMode = modelData.id
                    }
                }

                Repeater {
                    model: [
                        { id: "full", label: Translation.tr("Full bed") },
                        { id: "letter", label: "Letter" },
                        { id: "a4", label: "A4" },
                        { id: "photo4x6", label: "4×6" }
                    ]
                    delegate: PrintButton {
                        required property var modelData
                        implicitHeight: Math.round(28 * root.d)
                        selected: root.paper === modelData.id
                        text: modelData.label
                        onClicked: root.paper = modelData.id
                    }
                }

                Repeater {
                    model: root.sourceChoices
                    delegate: PrintButton {
                        required property var modelData
                        implicitHeight: Math.round(28 * root.d)
                        selected: root.sourceMode === modelData.id
                        text: modelData.label
                        onClicked: root.sourceMode = modelData.id
                    }
                }

                PrintButton {
                    implicitHeight: Math.round(28 * root.d)
                    selected: root.showToneControls || root.brightness !== 0 || root.contrast !== 0
                    text: Translation.tr("Brightness / Contrast")
                    onClicked: root.showToneControls = !root.showToneControls
                }
            }

            // Brightness & Contrast steppers (shown only when user opens Brightness / Contrast)
            RowLayout {
                visible: root.showToneControls
                Layout.fillWidth: true
                spacing: Math.round(8 * root.d)

                StyledText {
                    text: `${Translation.tr("Brightness")}: ${root.brightness}`
                    color: PrinterStyle.subtext
                    font.family: PrinterStyle.fontMain
                    font.pixelSize: PrinterStyle.typeCaption
                }
                PrintIconButton {
                    implicitWidth: Math.round(24 * root.d)
                    implicitHeight: Math.round(24 * root.d)
                    iconSize: Math.round(14 * root.d)
                    quiet: false
                    materialIcon: "remove"
                    onClicked: root.brightness = Math.max(-100, root.brightness - 10)
                }
                PrintIconButton {
                    implicitWidth: Math.round(24 * root.d)
                    implicitHeight: Math.round(24 * root.d)
                    iconSize: Math.round(14 * root.d)
                    quiet: false
                    materialIcon: "add"
                    onClicked: root.brightness = Math.min(100, root.brightness + 10)
                }

                StyledText {
                    Layout.leftMargin: Math.round(6 * root.d)
                    text: `${Translation.tr("Contrast")}: ${root.contrast}`
                    color: PrinterStyle.subtext
                    font.family: PrinterStyle.fontMain
                    font.pixelSize: PrinterStyle.typeCaption
                }
                PrintIconButton {
                    implicitWidth: Math.round(24 * root.d)
                    implicitHeight: Math.round(24 * root.d)
                    iconSize: Math.round(14 * root.d)
                    quiet: false
                    materialIcon: "remove"
                    onClicked: root.contrast = Math.max(-100, root.contrast - 10)
                }
                PrintIconButton {
                    implicitWidth: Math.round(24 * root.d)
                    implicitHeight: Math.round(24 * root.d)
                    iconSize: Math.round(14 * root.d)
                    quiet: false
                    materialIcon: "add"
                    onClicked: root.contrast = Math.min(100, root.contrast + 10)
                }

                Item { Layout.fillWidth: true }

                PrintButton {
                    visible: root.brightness !== 0 || root.contrast !== 0
                    implicitHeight: Math.round(24 * root.d)
                    text: Translation.tr("Reset")
                    onClicked: { root.brightness = 0; root.contrast = 0 }
                }
            }

            // Primary Scan, Quick Preview & Multi-page PDF actions
            PrintPlate {
                visible: PrinterState.scanError.length > 0
                Layout.fillWidth: true
                implicitHeight: errRow.implicitHeight + Math.round(14 * root.d)
                radius: PrinterStyle.radiusRow
                color: PrinterStyle.tintFill(PrinterStyle.danger)

                RowLayout {
                    id: errRow
                    width: parent.width - Math.round(20 * root.d)
                    x: Math.round(10 * root.d)
                    y: Math.round(7 * root.d)
                    spacing: Math.round(8 * root.d)

                    MaterialSymbol {
                        text: "error"
                        iconSize: Math.round(16 * root.d)
                        color: PrinterStyle.danger
                    }

                    StyledText {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        text: PrinterState.scanError
                        color: PrinterStyle.text
                        font.family: PrinterStyle.fontMain
                        font.pixelSize: PrinterStyle.typeCaption
                        font.weight: PrinterStyle.weight(Font.Medium)
                    }

                    PrintIconButton {
                        implicitWidth: Math.round(24 * root.d)
                        implicitHeight: Math.round(24 * root.d)
                        iconSize: Math.round(14 * root.d)
                        materialIcon: "close"
                        onClicked: PrinterState.scanError = ""
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                PrintButton {
                    visible: Boolean(PrinterState.health?.scannerApp)
                    implicitHeight: Math.round(34 * root.d)
                    text: Translation.tr("Open scanner")
                    onClicked: PrinterState.openScannerApp()
                }

                PrintButton {
                    visible: PrinterState.scanningNow || PrinterState.previewingScan
                    implicitHeight: Math.round(34 * root.d)
                    destructive: true
                    glyph: "stop_circle"
                    text: Translation.tr("Cancel")
                    onClicked: PrinterState.cancelScan()
                }

                PrintButton {
                    glyph: "visibility"
                    implicitHeight: Math.round(34 * root.d)
                    enabled: root.canScanNow
                    text: PrinterState.previewingScan ? Translation.tr("Previewing...") : Translation.tr("Preview")
                    onClicked: PrinterState.runScanPreview(root.scanMode, root.brightness, root.contrast, root.selectedDevice)
                }

                PrintButton {
                    visible: root.fmt === "pdf"
                    glyph: "post_add"
                    implicitHeight: Math.round(34 * root.d)
                    enabled: root.canScanNow
                    text: root.batchCount > 0
                        ? Translation.tr("+ Add page (%1)").arg(root.batchCount)
                        : Translation.tr("+ Multi-page PDF")
                    onClicked: PrinterState.scanAddPage(root.dpi, root.scanMode, root.paper, root.sourceMode, root.selectedDevice, root.brightness, root.contrast)
                }

                Item { Layout.fillWidth: true }

                PrintButton {
                    glyph: "document_scanner"
                    implicitHeight: Math.round(34 * root.d)
                    emphasized: true
                    enabled: root.canScanNow
                    text: PrinterState.scanningNow
                        ? Translation.tr("Scanning document...")
                        : Translation.tr("Scan to %1").arg(root.fmt.toUpperCase())
                    onClicked: PrinterState.runQuickScan(root.dpi, root.scanMode, root.fmt, root.paper, root.sourceMode, root.selectedDevice, root.brightness, root.contrast)
                }
            }
        }
    }

    // Multi-page PDF batch bar
    PrintPlate {
        visible: root.batchCount > 0
        Layout.fillWidth: true
        implicitHeight: Math.round(48 * root.d)
        radius: PrinterStyle.radiusTile
        lit: true
        color: PrinterStyle.tintFill(PrinterStyle.accent)

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Math.round(12 * root.d)
            anchors.rightMargin: Math.round(10 * root.d)
            spacing: Math.round(8 * root.d)

            MaterialSymbol {
                text: "picture_as_pdf"
                iconSize: Math.round(18 * root.d)
                color: PrinterStyle.accent
            }

            StyledText {
                Layout.fillWidth: true
                text: Translation.tr("%1 page(s) ready to combine into one PDF").arg(root.batchCount)
                color: PrinterStyle.text
                font.family: PrinterStyle.fontMain
                font.pixelSize: PrinterStyle.typeCaption
                font.weight: PrinterStyle.weight(Font.DemiBold)
            }

            PrintButton {
                implicitHeight: Math.round(28 * root.d)
                destructive: true
                text: Translation.tr("Clear")
                onClicked: PrinterState.clearBatchPages()
            }

            PrintButton {
                implicitHeight: Math.round(28 * root.d)
                emphasized: true
                enabled: !PrinterState.scanningNow
                text: Translation.tr("Save PDF")
                onClicked: PrinterState.saveBatchPdf(root.paper)
            }
        }
    }

    // Quick Preview + OCR / Compact PDF Enhancements
    ScanPdfOptionsCard {
        fmt: root.fmt
    }

    // Auto-open toggle
    PrintSettingRow {
        glyph: "open_in_new"
        title: Translation.tr("Open scan automatically")
        subtitle: Translation.tr("Preview saved PDF or image right after scanning finishes")
        checked: PrinterState.autoOpenScan
        onToggled: PrinterState.autoOpenScan = !PrinterState.autoOpenScan
    }

    // Last Saved Scan + 1-Click Photocopy
    PrintPlate {
        visible: PrinterState.lastScanPath.length > 0
        Layout.fillWidth: true
        implicitHeight: Math.round(48 * root.d)
        radius: PrinterStyle.radiusTile
        color: PrinterStyle.tintFill(PrinterStyle.success)

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Math.round(12 * root.d)
            anchors.rightMargin: Math.round(10 * root.d)
            spacing: Math.round(8 * root.d)

            StyledText {
                Layout.fillWidth: true
                elide: Text.ElideMiddle
                text: PrinterState.lastScanPath
                color: PrinterStyle.text
                font.family: PrinterStyle.fontMono
                font.pixelSize: PrinterStyle.typeCaption
            }

            PrintButton {
                implicitHeight: Math.round(28 * root.d)
                text: Translation.tr("Open")
                onClicked: PrinterState.openPath(PrinterState.lastScanPath)
            }

            PrintButton {
                visible: PrinterState.selectedPrinter !== null
                implicitHeight: Math.round(28 * root.d)
                emphasized: true
                text: Translation.tr("Copy / Print")
                onClicked: PrinterState.printFile(PrinterState.selectedPrinter.name, PrinterState.lastScanPath, 1, "", ["fit-to-page"])
            }
        }
    }
}
