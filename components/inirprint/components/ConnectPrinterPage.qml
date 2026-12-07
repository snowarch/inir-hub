pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

ColumnLayout {
    id: root
    readonly property real d: PrinterStyle.density

    property string printerName: ""
    property string deviceUri: ""
    property string driverMode: "auto" // "auto", "everywhere", "custom"
    property string selectedPpd: "everywhere"
    property string selectedDriverLabel: Translation.tr("IPP Everywhere (Driverless / Recommended)")
    property string customPpdPath: ""
    property string driverQuery: ""
    property string locationText: ""
    property bool printTestOnConnect: true
    property bool showDriverList: false

    readonly property string effectivePpd: root.driverMode === "everywhere"
        ? "everywhere"
        : (root.driverMode === "custom" ? root.customPpdPath.trim() : (root.selectedPpd || "everywhere"))
    readonly property bool uriAlreadyConnected: root.connectedPrinterForUri(root.deviceUri) !== null

    spacing: Math.round(10 * root.d)

    Component.onCompleted: {
        if (root.deviceUri.length === 0) {
            PrinterState.driverAdvice = null
            PrinterState.hostTestResult = null
        }
    }

    // Live USB & network hotplug watcher (runs ONLY while Connect page is visible and panel is open)
    Timer {
        interval: 5000
        repeat: true
        running: PrinterState.open && PrinterState.activePage === "connect" && PrinterState.autoWatchDevices && !PrinterState.discovering
        onTriggered: PrinterState.discoverDevices()
    }

    Connections {
        target: PrinterState
        function onDriverAdviceChanged(): void {
            const adv = PrinterState.driverAdvice
            if (!adv || !adv.ok) return
            const matches = adv.matches ?? []
            if (matches.length > 0 && root.driverMode === "auto") {
                root.selectedPpd = String(matches[0].ppd ?? "everywhere")
                root.selectedDriverLabel = String(matches[0].makeModel ?? root.selectedPpd)
                root.showDriverList = !Boolean(adv.installedExact)
            }
        }
    }

    function normalizeUriForMatch(u: string): string {
        // Keep ?serial=... so two identical USB printers are distinguished, ignore transient &interface=...
        return String(u || "").trim().toLowerCase().replace(/&interface=[^&]+/g, "")
    }

    function connectedPrinterForUri(u: string): var {
        const clean = root.normalizeUriForMatch(u)
        if (clean.length === 0) return null
        for (const p of (PrinterState.printers ?? [])) {
            const pu = root.normalizeUriForMatch(p.uri)
            if (pu.length > 0 && pu === clean) return p
        }
        return null
    }

    function sanitizeName(raw: string): string {
        const cleaned = String(raw || "").trim().replace(/[^A-Za-z0-9._-]+/g, "-").replace(/^-+|-+$/g, "")
        return cleaned.slice(0, 48)
    }

    function pickDevice(dev: var): void {
        const uri = String(dev.uri ?? "")
        const existing = root.connectedPrinterForUri(uri)
        if (existing) {
            PrinterState.driverAdvice = null
            PrinterState.selectPrinter(existing.name)
            PrinterState.setPage("overview")
            PrinterState.showToast(Translation.tr("Already connected: %1").arg(existing.info || existing.name), false)
            return
        }
        const model = String(dev.makeModel || dev.info || "Printer")
        if (uri.length > 0) root.deviceUri = uri
        root.printerName = root.sanitizeName(model)
        root.driverQuery = model.split(" ").slice(0, 3).join(" ")
        root.driverMode = "auto"
        PrinterState.adviseDriver(model, uri)
    }

    // Step 1: Discovered USB & Network Printers
    PrintPlate {
        Layout.fillWidth: true
        implicitHeight: discCol.implicitHeight + Math.round(22 * root.d)
        radius: PrinterStyle.radiusCard
        color: PrinterStyle.formPlate

        ColumnLayout {
            id: discCol
            width: parent.width - Math.round(26 * root.d)
            x: Math.round(13 * root.d)
            y: Math.round(11 * root.d)
            spacing: Math.round(7 * root.d)

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                StyledText {
                    Layout.fillWidth: true
                    text: Translation.tr("1. DETECTED PRINTERS (USB & NETWORK)")
                    color: PrinterStyle.subtext
                    font.family: PrinterStyle.fontLabel
                    font.pixelSize: Math.max(9, Math.round(9.5 * root.d))
                    font.weight: PrinterStyle.weight(Font.Bold)
                    font.letterSpacing: 0.7
                }

                PrintButton {
                    implicitHeight: Math.round(26 * root.d)
                    selected: PrinterState.autoWatchDevices
                    text: PrinterState.autoWatchDevices ? Translation.tr("Auto-watch: On") : Translation.tr("Auto-watch: Off")
                    onClicked: PrinterState.autoWatchDevices = !PrinterState.autoWatchDevices
                }

                PrintButton {
                    glyph: "refresh"
                    implicitHeight: Math.round(26 * root.d)
                    enabled: !PrinterState.discovering
                    text: PrinterState.discovering ? Translation.tr("Scanning...") : Translation.tr("Rescan")
                    onClicked: PrinterState.discoverDevices()
                }
            }

            StyledText {
                visible: PrinterState.discovering || (PrinterState.discoveredDevices ?? []).length === 0
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: PrinterState.discovering
                    ? Translation.tr("Searching USB, mDNS, and IPP printers...")
                    : Translation.tr("No printers detected right now. Power on your USB/Wi-Fi printer and tap Rescan, or enter its IP below.")
                color: PrinterStyle.subtext
                font.family: PrinterStyle.fontMain
                font.pixelSize: PrinterStyle.typeCaption
            }

            ColumnLayout {
                visible: (PrinterState.discoveredDevices ?? []).length > 0
                Layout.fillWidth: true
                spacing: Math.round(5 * root.d)

                Repeater {
                    model: (PrinterState.discoveredDevices ?? []).slice(0, 5)
                    delegate: PrintPlate {
                        id: devRow
                        required property var modelData
                        readonly property var linkedPrinter: root.connectedPrinterForUri(String(devRow.modelData.uri ?? ""))
                        readonly property bool isConnected: linkedPrinter !== null
                        readonly property bool picked: !isConnected && root.deviceUri.length > 0 && root.deviceUri === String(devRow.modelData.uri ?? "")
                        Layout.fillWidth: true
                        implicitHeight: Math.round(44 * root.d)
                        radius: PrinterStyle.radiusRow
                        lit: devRow.picked || devRow.isConnected
                        color: devRow.picked
                            ? (PrinterStyle.isNihil ? PrinterStyle.accentFill : PrinterStyle.tintFill(PrinterStyle.accent))
                            : (devRow.isConnected
                                ? PrinterStyle.tintFill(PrinterStyle.success)
                                : (devMouse.containsMouse ? PrinterStyle.fillHover : PrinterStyle.fill))

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(10 * root.d)
                            anchors.rightMargin: Math.round(10 * root.d)
                            spacing: Math.round(8 * root.d)

                            MaterialSymbol {
                                text: devRow.isConnected ? "check_circle" : (devRow.modelData.connectionKind === "usb" ? "usb" : "wifi")
                                iconSize: Math.round(17 * root.d)
                                fill: devRow.isConnected ? 1 : 0
                                color: devRow.isConnected
                                    ? PrinterStyle.success
                                    : (devRow.picked && PrinterStyle.isNihil ? PrinterStyle.inkOnAccentFill : PrinterStyle.accent)
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                StyledText {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: String(devRow.modelData.makeModel || devRow.modelData.info || devRow.modelData.uri)
                                    color: devRow.picked && PrinterStyle.isNihil ? PrinterStyle.inkOnAccentFill : PrinterStyle.text
                                    font.family: PrinterStyle.fontMain
                                    font.pixelSize: PrinterStyle.typeCaption
                                    font.weight: PrinterStyle.weight(Font.DemiBold)
                                }

                                StyledText {
                                    Layout.fillWidth: true
                                    elide: Text.ElideMiddle
                                    text: String(devRow.modelData.uri || devRow.modelData.info || "")
                                    color: devRow.picked && PrinterStyle.isNihil ? PrinterStyle.inkOnAccentFill : PrinterStyle.subtext
                                    font.family: PrinterStyle.fontMono
                                    font.pixelSize: Math.max(8.5, Math.round(9.5 * root.d))
                                }
                            }

                            StyledText {
                                visible: devRow.isConnected
                                text: Translation.tr("Connected")
                                color: PrinterStyle.success
                                font.family: PrinterStyle.fontMain
                                font.pixelSize: PrinterStyle.typeCaption
                                font.weight: PrinterStyle.weight(Font.Bold)
                            }
                        }

                        MouseArea {
                            id: devMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.pickDevice(devRow.modelData)
                        }
                    }
                }
            }
        }
    }

    // Step 2: Name, URI & Network Reachability Test
    PrintPlate {
        Layout.fillWidth: true
        implicitHeight: connCol.implicitHeight + Math.round(22 * root.d)
        radius: PrinterStyle.radiusCard
        color: PrinterStyle.formPlate

        ColumnLayout {
            id: connCol
            width: parent.width - Math.round(26 * root.d)
            x: Math.round(13 * root.d)
            y: Math.round(11 * root.d)
            spacing: Math.round(7 * root.d)

            RowLayout {
                Layout.fillWidth: true

                StyledText {
                    Layout.fillWidth: true
                    text: Translation.tr("2. CONNECTION & ADDRESS")
                    color: PrinterStyle.subtext
                    font.family: PrinterStyle.fontLabel
                    font.pixelSize: Math.max(9, Math.round(9.5 * root.d))
                    font.weight: PrinterStyle.weight(Font.Bold)
                    font.letterSpacing: 0.7
                }

                Row {
                    spacing: Math.round(4 * root.d)
                    Repeater {
                        model: [
                            { label: "IPP", tpl: "ipp://192.168.1.50/ipp/print" },
                            { label: "Socket", tpl: "socket://192.168.1.50:9100" },
                            { label: "LPD", tpl: "lpd://192.168.1.50/queue" },
                            { label: "SMB", tpl: "smb://192.168.1.50/printer" }
                        ]
                        delegate: PrintButton {
                            required property var modelData
                            implicitHeight: Math.round(24 * root.d)
                            text: modelData.label
                            onClicked: root.deviceUri = modelData.tpl
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * root.d)

                PrintPlate {
                    Layout.preferredWidth: Math.round(180 * root.d)
                    implicitHeight: Math.round(34 * root.d)
                    radius: PrinterStyle.radiusRow
                    color: PrinterStyle.fill

                    TextInput {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(10 * root.d)
                        anchors.rightMargin: Math.round(10 * root.d)
                        verticalAlignment: TextInput.AlignVCenter
                        text: root.printerName
                        onTextEdited: root.printerName = text
                        color: PrinterStyle.text
                        font.family: PrinterStyle.fontMain
                        font.pixelSize: PrinterStyle.typeCaption
                        clip: true

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: parent.text.length === 0
                            text: Translation.tr("Printer name (e.g. Epson-L3150)")
                            color: PrinterStyle.muted
                            font.family: PrinterStyle.fontMain
                            font.pixelSize: PrinterStyle.typeCaption
                        }
                    }
                }

                PrintPlate {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(34 * root.d)
                    radius: PrinterStyle.radiusRow
                    color: PrinterStyle.fill

                    TextInput {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(10 * root.d)
                        anchors.rightMargin: Math.round(10 * root.d)
                        verticalAlignment: TextInput.AlignVCenter
                        text: root.deviceUri
                        onTextEdited: root.deviceUri = text
                        color: PrinterStyle.text
                        font.family: PrinterStyle.fontMono
                        font.pixelSize: PrinterStyle.typeCaption
                        clip: true

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: parent.text.length === 0
                            text: Translation.tr("IP or URI (192.168.1.50 or usb://...)")
                            color: PrinterStyle.muted
                            font.family: PrinterStyle.fontMain
                            font.pixelSize: PrinterStyle.typeCaption
                        }
                    }
                }

                PrintButton {
                    implicitHeight: Math.round(34 * root.d)
                    enabled: root.deviceUri.trim().length > 0 && !root.deviceUri.startsWith("usb://") && !PrinterState.testingHost
                    text: PrinterState.testingHost ? "..." : Translation.tr("Test IP")
                    onClicked: PrinterState.testNetworkHost(root.deviceUri.trim())
                }
            }

            Flow {
                visible: Boolean(PrinterState.hostTestResult?.ok) && (PrinterState.hostTestResult?.openPorts ?? []).length > 0
                Layout.fillWidth: true
                spacing: Math.round(5 * root.d)

                Repeater {
                    model: PrinterState.hostTestResult?.openPorts ?? []
                    delegate: PrintButton {
                        required property var modelData
                        implicitHeight: Math.round(26 * root.d)
                        selected: root.deviceUri === String(modelData.uri)
                        text: `${modelData.protocol}:${modelData.port}`
                        onClicked: {
                            if (modelData.protocol === "Web UI") PrinterState.openUrl(String(modelData.uri))
                            else root.deviceUri = String(modelData.uri)
                        }
                    }
                }
            }
        }
    }

    // Smart Driver Advisor Card (auto-hides snippet when driver is ready, disappears once connected)
    DriverAdvisorCard {
        Layout.fillWidth: true
        alreadyConnected: root.uriAlreadyConnected
    }

    // Step 3: Driver / PPD Selection
    DriverPickerCard {
        id: drvPicker
        driverMode: root.driverMode
        selectedPpd: root.selectedPpd
        selectedDriverLabel: root.selectedDriverLabel
        customPpdPath: root.customPpdPath
        driverQuery: root.driverQuery
        printerName: root.printerName
        deviceUri: root.deviceUri
        showDriverList: root.showDriverList
        onPickDriverMode: m => root.driverMode = m
        onPickDriver: (ppd, lbl) => {
            root.selectedPpd = ppd
            root.selectedDriverLabel = lbl
        }
        onUpdateCustomPpd: p => root.customPpdPath = p
        onUpdateDriverQuery: q => root.driverQuery = q
        onToggleDriverList: root.showDriverList = !root.showDriverList
    }

    // Step 4: Print Test PDF on Connect + Connect Button
    PrintSettingRow {
        glyph: "fact_check"
        title: Translation.tr("Print test PDF on connect")
        subtitle: Translation.tr("Automatically prints the minimal iNiR Shell color & connection test page")
        checked: root.printTestOnConnect
        onToggled: root.printTestOnConnect = !root.printTestOnConnect

        PrintButton {
            glyph: "visibility"
            implicitHeight: Math.round(28 * root.d)
            text: Translation.tr("Preview PDF")
            onClicked: PrinterState.previewTestPdf()
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(8 * root.d)

        StyledText {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: root.uriAlreadyConnected
                ? Translation.tr("This printer URI is already connected")
                : `${Translation.tr("Driver")}: ${root.driverMode === "custom" ? (root.customPpdPath || Translation.tr("Select a .ppd file")) : (root.driverMode === "everywhere" ? "IPP Everywhere" : root.selectedDriverLabel)}`
            color: root.uriAlreadyConnected ? PrinterStyle.success : PrinterStyle.subtext
            font.family: PrinterStyle.fontMain
            font.pixelSize: PrinterStyle.typeCaption
        }

        PrintButton {
            glyph: "add_circle"
            implicitHeight: Math.round(36 * root.d)
            emphasized: true
            enabled: root.printerName.trim().length > 0 && root.deviceUri.trim().length > 0 && root.effectivePpd.length > 0 && !PrinterState.busyAction
            text: PrinterState.busyAction ? Translation.tr("Connecting...") : Translation.tr("Connect printer")
            onClicked: {
                const rawUri = root.deviceUri.trim()
                const finalUri = rawUri.indexOf("://") >= 0 || rawUri.startsWith("hp:")
                    ? rawUri
                    : `ipp://${rawUri}/ipp/print`
                PrinterState.addPrinter(
                    root.sanitizeName(root.printerName),
                    finalUri,
                    root.effectivePpd,
                    root.printerName.trim(),
                    root.locationText.trim(),
                    root.printTestOnConnect
                )
            }
        }
    }
}
