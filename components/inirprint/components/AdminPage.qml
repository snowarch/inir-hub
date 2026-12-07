pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

ColumnLayout {
    id: root
    readonly property real d: PrinterStyle.density
    readonly property var printer: PrinterState.selectedPrinter

    property string tab: root.printer ? "general" : "server" // "general", "policies", "maintenance", "server"
    property string nameDraft: ""
    property string infoDraft: ""
    property string locationDraft: ""
    property string uriDraft: ""
    property string policyDraft: "stop-printer"
    property string bannerStartDraft: "none"
    property string bannerEndDraft: "none"
    property string accessMode: "all"
    property string usersCsv: ""
    property bool confirmDelete: false
    property string customPpdDraft: ""

    function syncFromPrinter(): void {
        if (!root.printer) return
        root.nameDraft = String(root.printer.name ?? "")
        root.infoDraft = String(root.printer.info ?? "")
        root.locationDraft = String(root.printer.location ?? "")
        root.uriDraft = String(root.printer.uri ?? "")
        root.policyDraft = String(root.printer.errorPolicy ?? "stop-printer")
        root.bannerStartDraft = String(root.printer.bannerStart ?? "none")
        root.bannerEndDraft = String(root.printer.bannerEnd ?? "none")
        const allowed = root.printer.usersAllowed ?? []
        const denied = root.printer.usersDenied ?? []
        if (allowed.length > 0 && !(allowed.length === 1 && allowed[0] === "all")) {
            root.accessMode = "allow"
            root.usersCsv = allowed.join(", ")
        } else if (denied.length > 0) {
            root.accessMode = "deny"
            root.usersCsv = denied.join(", ")
        } else {
            root.accessMode = "all"
            root.usersCsv = ""
        }
        root.confirmDelete = false
    }

    Component.onCompleted: {
        root.syncFromPrinter()
        if (PrinterState.open && !PrinterState.serverSettingsLoading)
            PrinterState.loadServerSettings()
    }
    onPrinterChanged: root.syncFromPrinter()

    spacing: Math.round(12 * root.d)

    // Top 4-tab bar
    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(6 * root.d)

        Repeater {
            model: [
                { id: "general", label: Translation.tr("General & URI"), show: root.printer !== null },
                { id: "policies", label: Translation.tr("Policies & access"), show: root.printer !== null },
                { id: "maintenance", label: Translation.tr("Maintenance"), show: root.printer !== null },
                { id: "server", label: Translation.tr("CUPS server"), show: true }
            ].filter(t => t.show)

            delegate: PrintButton {
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: Math.round(32 * root.d)
                selected: root.tab === modelData.id
                text: modelData.label
                onClicked: root.tab = modelData.id
            }
        }
    }

    // TAB 1: General, Rename & Device URI
    PrintPlate {
        visible: root.tab === "general" && root.printer !== null
        Layout.fillWidth: true
        implicitHeight: genCol.implicitHeight + Math.round(28 * root.d)
        radius: PrinterStyle.radiusCard
        color: PrinterStyle.formPlate

        ColumnLayout {
            id: genCol
            width: parent.width - Math.round(28 * root.d)
            x: Math.round(14 * root.d)
            y: Math.round(14 * root.d)
            spacing: Math.round(10 * root.d)

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: Math.round(8 * root.d)
                rowSpacing: Math.round(8 * root.d)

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
                        text: root.infoDraft
                        onTextEdited: root.infoDraft = text
                        color: PrinterStyle.text
                        font.family: PrinterStyle.fontMain
                        font.pixelSize: PrinterStyle.typeCaption
                        clip: true

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: parent.text.length === 0
                            text: Translation.tr("Description / display name")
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
                        text: root.locationDraft
                        onTextEdited: root.locationDraft = text
                        color: PrinterStyle.text
                        font.family: PrinterStyle.fontMain
                        font.pixelSize: PrinterStyle.typeCaption
                        clip: true

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: parent.text.length === 0
                            text: Translation.tr("Location (e.g. Desk, Office)")
                            color: PrinterStyle.muted
                            font.family: PrinterStyle.fontMain
                            font.pixelSize: PrinterStyle.typeCaption
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * root.d)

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
                        text: root.nameDraft
                        onTextEdited: root.nameDraft = text
                        color: PrinterStyle.text
                        font.family: PrinterStyle.fontMono
                        font.pixelSize: PrinterStyle.typeCaption
                        clip: true
                    }
                }

                PrintButton {
                    implicitHeight: Math.round(34 * root.d)
                    enabled: root.printer !== null && root.nameDraft.trim().length > 0 && root.nameDraft.trim() !== root.printer.name && !PrinterState.busyAction
                    text: Translation.tr("Rename queue")
                    onClicked: PrinterState.renamePrinter(root.printer.name, root.nameDraft.trim())
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * root.d)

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
                        text: root.uriDraft
                        onTextEdited: root.uriDraft = text
                        color: PrinterStyle.text
                        font.family: PrinterStyle.fontMono
                        font.pixelSize: PrinterStyle.typeCaption
                        clip: true
                    }
                }

                PrintButton {
                    implicitHeight: Math.round(34 * root.d)
                    enabled: root.printer !== null && root.uriDraft.trim().length > 0 && root.uriDraft.trim() !== root.printer.uri && !PrinterState.busyAction
                    text: Translation.tr("Update URI")
                    onClicked: PrinterState.setPrinterDevice(root.printer.name, root.uriDraft.trim())
                }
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
                        text: root.customPpdDraft
                        onTextEdited: root.customPpdDraft = text
                        color: PrinterStyle.text
                        font.family: PrinterStyle.fontMono
                        font.pixelSize: PrinterStyle.typeCaption
                        clip: true

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: parent.text.length === 0
                            text: Translation.tr("Change driver: 'everywhere' or /path/to/custom.ppd")
                            color: PrinterStyle.muted
                            font.family: PrinterStyle.fontMain
                            font.pixelSize: PrinterStyle.typeCaption
                        }
                    }
                }

                PrintButton {
                    implicitHeight: Math.round(32 * root.d)
                    text: Translation.tr("Browse .ppd")
                    onClicked: PrinterState.pickPpdFile(p => { root.customPpdDraft = p })
                }

                PrintButton {
                    implicitHeight: Math.round(32 * root.d)
                    enabled: root.printer !== null && root.customPpdDraft.trim().length > 0 && !PrinterState.busyAction
                    text: Translation.tr("Apply driver")
                    onClicked: PrinterState.setPrinterDriver(
                        root.printer.name,
                        root.uriDraft.trim() || root.printer.uri,
                        root.customPpdDraft.trim(),
                        root.infoDraft.trim() || root.printer.info,
                        root.locationDraft.trim()
                    )
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                PrintButton {
                    implicitHeight: Math.round(34 * root.d)
                    emphasized: true
                    enabled: root.printer !== null && !PrinterState.busyAction
                    text: Translation.tr("Save general")
                    onClicked: PrinterState.setPrinterMeta(
                        root.printer.name,
                        root.infoDraft.trim() || root.printer.name,
                        root.locationDraft.trim(),
                        root.policyDraft
                    )
                }
            }
        }
    }

    // TAB 2: Policies, Banners & User Access
    PrintPlate {
        visible: root.tab === "policies" && root.printer !== null
        Layout.fillWidth: true
        implicitHeight: polCol.implicitHeight + Math.round(28 * root.d)
        radius: PrinterStyle.radiusCard
        color: PrinterStyle.formPlate

        ColumnLayout {
            id: polCol
            width: parent.width - Math.round(28 * root.d)
            x: Math.round(14 * root.d)
            y: Math.round(14 * root.d)
            spacing: Math.round(10 * root.d)

            StyledText {
                text: Translation.tr("ERROR POLICY")
                color: PrinterStyle.subtext
                font.family: PrinterStyle.fontLabel
                font.pixelSize: Math.max(9, Math.round(9.5 * root.d))
                font.weight: PrinterStyle.weight(Font.Bold)
            }

            Flow {
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)
                Repeater {
                    model: [
                        { id: "stop-printer", label: Translation.tr("Pause printer") },
                        { id: "retry-current-job", label: Translation.tr("Retry current job") },
                        { id: "retry-job", label: Translation.tr("Retry later") },
                        { id: "abort-job", label: Translation.tr("Abort job") }
                    ]
                    delegate: PrintButton {
                        required property var modelData
                        implicitHeight: Math.round(30 * root.d)
                        selected: root.policyDraft === modelData.id
                        text: modelData.label
                        onClicked: {
                            root.policyDraft = modelData.id
                            if (root.printer)
                                PrinterState.setPrinterMeta(root.printer.name, root.infoDraft.trim() || root.printer.name, root.locationDraft.trim(), modelData.id)
                        }
                    }
                }
            }

            StyledText {
                text: Translation.tr("BANNER / COVER SHEETS")
                color: PrinterStyle.subtext
                font.family: PrinterStyle.fontLabel
                font.pixelSize: Math.max(9, Math.round(9.5 * root.d))
                font.weight: PrinterStyle.weight(Font.Bold)
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                PrintButton {
                    implicitHeight: Math.round(30 * root.d)
                    selected: root.bannerStartDraft !== "none"
                    text: `${Translation.tr("Start")}: ${root.bannerStartDraft}`
                    onClicked: {
                        const opts = ["none", "standard", "confidential", "classified"]
                        root.bannerStartDraft = opts[(opts.indexOf(root.bannerStartDraft) + 1) % opts.length]
                    }
                }

                PrintButton {
                    implicitHeight: Math.round(30 * root.d)
                    selected: root.bannerEndDraft !== "none"
                    text: `${Translation.tr("End")}: ${root.bannerEndDraft}`
                    onClicked: {
                        const opts = ["none", "standard", "confidential", "classified"]
                        root.bannerEndDraft = opts[(opts.indexOf(root.bannerEndDraft) + 1) % opts.length]
                    }
                }

                Item { Layout.fillWidth: true }

                PrintButton {
                    implicitHeight: Math.round(30 * root.d)
                    enabled: root.printer !== null && !PrinterState.busyAction
                    text: Translation.tr("Apply banners")
                    onClicked: PrinterState.setPrinterBanners(root.printer.name, root.bannerStartDraft, root.bannerEndDraft)
                }
            }

            StyledText {
                text: Translation.tr("USER ACCESS CONTROL")
                color: PrinterStyle.subtext
                font.family: PrinterStyle.fontLabel
                font.pixelSize: Math.max(9, Math.round(9.5 * root.d))
                font.weight: PrinterStyle.weight(Font.Bold)
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                Repeater {
                    model: [
                        { id: "all", label: Translation.tr("All users") },
                        { id: "allow", label: Translation.tr("Allow only") },
                        { id: "deny", label: Translation.tr("Deny list") }
                    ]
                    delegate: PrintButton {
                        required property var modelData
                        implicitHeight: Math.round(30 * root.d)
                        selected: root.accessMode === modelData.id
                        text: modelData.label
                        onClicked: root.accessMode = modelData.id
                    }
                }

                PrintPlate {
                    visible: root.accessMode !== "all"
                    Layout.fillWidth: true
                    implicitHeight: Math.round(30 * root.d)
                    radius: PrinterStyle.radiusRow
                    color: PrinterStyle.fill

                    TextInput {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(8 * root.d)
                        anchors.rightMargin: Math.round(8 * root.d)
                        verticalAlignment: TextInput.AlignVCenter
                        text: root.usersCsv
                        onTextEdited: root.usersCsv = text
                        color: PrinterStyle.text
                        font.family: PrinterStyle.fontMono
                        font.pixelSize: PrinterStyle.typeCaption
                        clip: true

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: parent.text.length === 0
                            text: Translation.tr("user1, user2")
                            color: PrinterStyle.muted
                            font.family: PrinterStyle.fontMono
                            font.pixelSize: PrinterStyle.typeCaption
                        }
                    }
                }

                PrintButton {
                    implicitHeight: Math.round(30 * root.d)
                    enabled: root.printer !== null && !PrinterState.busyAction
                    text: Translation.tr("Apply")
                    onClicked: PrinterState.setPrinterUsers(root.printer.name, root.accessMode, root.usersCsv)
                }
            }
        }
    }

    // TAB 3: Maintenance (Test PDF enabled ONLY when connected/ready)
    ColumnLayout {
        visible: root.tab === "maintenance" && root.printer !== null
        Layout.fillWidth: true
        spacing: Math.round(8 * root.d)

        PrintSettingRow {
            glyph: "fact_check"
            title: Translation.tr("iNiR Shell test PDF")
            subtitle: PrinterState.selectedPrinterReady
                ? Translation.tr("Printer is ready. Print or preview the minimal English CMYK test page.")
                : Translation.tr("Connect and resume this printer to enable test printing.")
            showSwitch: false

            PrintButton {
                implicitHeight: Math.round(30 * root.d)
                text: Translation.tr("Preview PDF")
                onClicked: PrinterState.previewTestPdf()
            }

            PrintButton {
                implicitHeight: Math.round(30 * root.d)
                emphasized: PrinterState.selectedPrinterReady
                enabled: PrinterState.selectedPrinterReady && !PrinterState.busyAction
                text: Translation.tr("Print test PDF")
                onClicked: PrinterState.printTestPage(root.printer.name)
            }
        }

        PrintSettingRow {
            glyph: "palette"
            title: Translation.tr("Nozzle check")
            subtitle: Translation.tr("Inspect CMYK printhead alignment and unclogged nozzles")
            showSwitch: false

            PrintButton {
                implicitHeight: Math.round(30 * root.d)
                enabled: PrinterState.selectedPrinterReady && !PrinterState.busyAction
                text: Translation.tr("Run")
                onClicked: PrinterState.printNozzleCheck(root.printer.name)
            }
        }

        PrintSettingRow {
            glyph: "cleaning_services"
            title: Translation.tr("Clean printheads")
            subtitle: Boolean(PrinterState.health?.headCleanAvailable)
                ? Translation.tr("Run hardware nozzle cleaning cycle (Epson escputil / HP HPLIP)")
                : Translation.tr("Install escputil (gutenprint) or hplip to enable hardware head cleaning")
            showSwitch: false

            PrintButton {
                implicitHeight: Math.round(30 * root.d)
                enabled: Boolean(PrinterState.health?.headCleanAvailable) && PrinterState.selectedPrinterReady && !PrinterState.busyAction
                text: Translation.tr("Clean")
                onClicked: PrinterState.cleanPrintHead(root.printer.name)
            }
        }

        PrintSettingRow {
            visible: Boolean(PrinterState.health?.headAlignAvailable) || root.printer?.brand === "HP"
            glyph: "straighten"
            title: Translation.tr("Align printheads")
            subtitle: Boolean(PrinterState.health?.headAlignAvailable)
                ? Translation.tr("Run hardware cartridge alignment (HP HPLIP)")
                : Translation.tr("Install hplip (hp-align) to run hardware alignment")
            showSwitch: false

            PrintButton {
                implicitHeight: Math.round(30 * root.d)
                enabled: Boolean(PrinterState.health?.headAlignAvailable) && PrinterState.selectedPrinterReady && !PrinterState.busyAction
                text: Translation.tr("Align")
                onClicked: PrinterState.alignPrintHead(root.printer.name)
            }
        }

        PrintSettingRow {
            glyph: "delete_forever"
            title: Translation.tr("Remove printer")
            subtitle: Translation.tr("Delete this print queue from CUPS (requires PolicyKit)")
            showSwitch: false

            PrintButton {
                implicitHeight: Math.round(30 * root.d)
                enabled: !PrinterState.busyAction
                text: Translation.tr("Clear queue")
                onClicked: PrinterState.purgeJobs(root.printer.name)
            }

            PrintButton {
                implicitHeight: Math.round(30 * root.d)
                destructive: true
                emphasized: root.confirmDelete
                enabled: !PrinterState.busyAction
                text: root.confirmDelete ? Translation.tr("Confirm remove") : Translation.tr("Remove")
                onClicked: {
                    if (!root.confirmDelete) root.confirmDelete = true
                    else {
                        root.confirmDelete = false
                        PrinterState.deletePrinter(root.printer.name)
                    }
                }
            }
        }
    }

    // TAB 4: CUPS Server Administration
    CupsServerSection {
        visible: root.tab === "server"
        Layout.fillWidth: true
    }
}
