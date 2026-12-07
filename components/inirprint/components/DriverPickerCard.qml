pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

PrintPlate {
    id: root
    readonly property real d: PrinterStyle.density

    property string driverMode: "auto" // "auto", "everywhere", "custom"
    property string selectedPpd: "everywhere"
    property string selectedDriverLabel: Translation.tr("IPP Everywhere (Driverless / Recommended)")
    property string customPpdPath: ""
    property string driverQuery: ""
    property string printerName: ""
    property string deviceUri: ""
    property bool showDriverList: false

    signal pickDriverMode(string mode)
    signal pickDriver(string ppd, string label)
    signal updateCustomPpd(string path)
    signal updateDriverQuery(string query)
    signal toggleDriverList()

    Layout.fillWidth: true
    implicitHeight: drvCol.implicitHeight + Math.round(22 * root.d)
    radius: PrinterStyle.radiusCard
    color: PrinterStyle.formPlate

    ColumnLayout {
        id: drvCol
        width: parent.width - Math.round(26 * root.d)
        x: Math.round(13 * root.d)
        y: Math.round(11 * root.d)
        spacing: Math.round(7 * root.d)

        RowLayout {
            Layout.fillWidth: true

            StyledText {
                Layout.fillWidth: true
                text: Translation.tr("3. DRIVER / PPD SELECTION")
                color: PrinterStyle.subtext
                font.family: PrinterStyle.fontLabel
                font.pixelSize: Math.max(9, Math.round(9.5 * root.d))
                font.weight: PrinterStyle.weight(Font.Bold)
                font.letterSpacing: 0.7
            }

            PrintButton {
                visible: root.driverMode === "auto"
                implicitHeight: Math.round(24 * root.d)
                text: root.showDriverList ? Translation.tr("Hide list") : Translation.tr("Change driver")
                onClicked: root.toggleDriverList()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(6 * root.d)

            Repeater {
                model: [
                    { id: "auto", label: Translation.tr("Installed / Search PPD") },
                    { id: "everywhere", label: Translation.tr("Driverless (IPP)") },
                    { id: "custom", label: Translation.tr("Custom .ppd file") }
                ]
                delegate: PrintButton {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: Math.round(30 * root.d)
                    selected: root.driverMode === modelData.id
                    text: modelData.label
                    onClicked: root.pickDriverMode(modelData.id)
                }
            }
        }

        // Compact selected driver summary when list is collapsed
        StyledText {
            visible: root.driverMode === "auto" && !root.showDriverList
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: `${Translation.tr("Selected driver")}: ${root.selectedDriverLabel}`
            color: PrinterStyle.text
            font.family: PrinterStyle.fontMain
            font.pixelSize: PrinterStyle.typeCaption
            font.weight: PrinterStyle.weight(Font.Medium)
        }

        // Mode A: Expandable PPD Search & List
        ColumnLayout {
            visible: root.driverMode === "auto" && root.showDriverList
            Layout.fillWidth: true
            spacing: Math.round(6 * root.d)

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
                        text: root.driverQuery
                        onTextEdited: root.updateDriverQuery(text)
                        onAccepted: PrinterState.adviseDriver(root.driverQuery, root.deviceUri)
                        color: PrinterStyle.text
                        font.family: PrinterStyle.fontMain
                        font.pixelSize: PrinterStyle.typeCaption
                        clip: true

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: parent.text.length === 0
                            text: Translation.tr("Type printer brand/model (e.g. Epson L3150, Brother HL)...")
                            color: PrinterStyle.muted
                            font.family: PrinterStyle.fontMain
                            font.pixelSize: PrinterStyle.typeCaption
                        }
                    }
                }

                PrintButton {
                    implicitHeight: Math.round(32 * root.d)
                    enabled: !PrinterState.advisingDriver
                    text: PrinterState.advisingDriver ? "..." : Translation.tr("Analyze & find")
                    onClicked: PrinterState.adviseDriver(root.driverQuery || root.printerName, root.deviceUri)
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.round(4 * root.d)

                Repeater {
                    model: (PrinterState.availableDrivers ?? []).slice(0, 4)
                    delegate: PrintPlate {
                        id: drvRow
                        required property var modelData
                        readonly property bool picked: root.selectedPpd === String(drvRow.modelData.ppd ?? "")
                        Layout.fillWidth: true
                        implicitHeight: Math.round(30 * root.d)
                        radius: PrinterStyle.radiusRow
                        lit: drvRow.picked
                        color: drvRow.picked
                            ? (PrinterStyle.isNihil ? PrinterStyle.accentFill : PrinterStyle.tintFill(PrinterStyle.accent))
                            : (drvMouse.containsMouse ? PrinterStyle.fillHover : PrinterStyle.fill)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(10 * root.d)
                            anchors.rightMargin: Math.round(10 * root.d)
                            spacing: Math.round(6 * root.d)

                            StyledText {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: String(drvRow.modelData.makeModel || drvRow.modelData.ppd)
                                color: drvRow.picked && PrinterStyle.isNihil ? PrinterStyle.inkOnAccentFill : PrinterStyle.text
                                font.family: PrinterStyle.fontMain
                                font.pixelSize: PrinterStyle.typeCaption
                                font.weight: PrinterStyle.weight(drvRow.picked ? Font.DemiBold : Font.Normal)
                            }

                            StyledText {
                                visible: String(drvRow.modelData.matchKind ?? "") === "recommended"
                                text: Translation.tr("Recommended")
                                color: drvRow.picked && PrinterStyle.isNihil ? PrinterStyle.inkOnAccentFill : PrinterStyle.success
                                font.family: PrinterStyle.fontMain
                                font.pixelSize: Math.max(8.5, Math.round(9.5 * root.d))
                                font.weight: PrinterStyle.weight(Font.Bold)
                            }
                        }

                        MouseArea {
                            id: drvMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.pickDriver(
                                String(drvRow.modelData.ppd ?? "everywhere"),
                                String(drvRow.modelData.makeModel ?? drvRow.modelData.ppd ?? "everywhere")
                            )
                        }
                    }
                }
            }
        }

        // Mode B: Driverless explanation
        StyledText {
            visible: root.driverMode === "everywhere"
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: Translation.tr("Uses universal IPP Everywhere / AirPrint driverless mode (ideal for modern Wi-Fi and Ethernet printers without extra packages).")
            color: PrinterStyle.subtext
            font.family: PrinterStyle.fontMain
            font.pixelSize: PrinterStyle.typeCaption
        }

        // Mode C: Custom .ppd file picker
        RowLayout {
            visible: root.driverMode === "custom"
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
                    text: root.customPpdPath
                    onTextEdited: root.updateCustomPpd(text)
                    color: PrinterStyle.text
                    font.family: PrinterStyle.fontMono
                    font.pixelSize: PrinterStyle.typeCaption
                    clip: true

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: parent.text.length === 0
                        text: Translation.tr("Path to custom .ppd or .ppd.gz file...")
                        color: PrinterStyle.muted
                        font.family: PrinterStyle.fontMain
                        font.pixelSize: PrinterStyle.typeCaption
                    }
                }
            }

            PrintButton {
                implicitHeight: Math.round(32 * root.d)
                text: Translation.tr("Browse .ppd")
                onClicked: PrinterState.pickPpdFile(p => { root.updateCustomPpd(p) })
            }
        }
    }
}
