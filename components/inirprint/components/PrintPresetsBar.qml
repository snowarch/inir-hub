pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

ColumnLayout {
    id: root
    readonly property real d: PrinterStyle.density
    property string activePresetId: ""
    property bool addingPreset: false
    property string newPresetName: ""

    property int currentCopies: 1
    property string currentDuplex: "one-sided"
    property string currentColor: "auto"
    property bool currentLandscape: false
    property int currentNup: 1
    property bool currentFit: true

    signal applyPreset(var preset)

    readonly property var builtInPresets: [
        { id: "standard", name: Translation.tr("Standard"), copies: 1, duplexMode: "one-sided", colorMode: "auto", landscape: false, nup: 1, fitToPage: true, builtIn: true },
        { id: "eco", name: Translation.tr("Eco draft"), copies: 1, duplexMode: "two-sided-long-edge", colorMode: "mono", landscape: false, nup: 2, fitToPage: true, builtIn: true },
        { id: "photo", name: Translation.tr("Photo / Fit"), copies: 1, duplexMode: "one-sided", colorMode: "auto", landscape: false, nup: 1, fitToPage: true, builtIn: true },
        { id: "booklet", name: Translation.tr("2-up duplex"), copies: 1, duplexMode: "two-sided-long-edge", colorMode: "auto", landscape: true, nup: 2, fitToPage: true, builtIn: true }
    ]

    Layout.fillWidth: true
    spacing: Math.round(6 * root.d)

    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(6 * root.d)

        StyledText {
            Layout.fillWidth: true
            text: Translation.tr("PRINT PRESETS")
            color: PrinterStyle.subtext
            font.family: PrinterStyle.fontLabel
            font.pixelSize: Math.max(9, Math.round(9.5 * root.d))
            font.weight: PrinterStyle.weight(Font.Bold)
            font.letterSpacing: 0.7
        }

        PrintButton {
            glyph: root.addingPreset ? "close" : "bookmark_add"
            implicitHeight: Math.round(24 * root.d)
            text: root.addingPreset ? Translation.tr("Cancel") : Translation.tr("Save preset")
            onClicked: root.addingPreset = !root.addingPreset
        }
    }

    // Inline save custom preset form
    RowLayout {
        visible: root.addingPreset
        Layout.fillWidth: true
        spacing: Math.round(6 * root.d)

        PrintPlate {
            Layout.fillWidth: true
            implicitHeight: Math.round(30 * root.d)
            radius: PrinterStyle.radiusRow
            color: PrinterStyle.fill

            TextInput {
                anchors.fill: parent
                anchors.leftMargin: Math.round(10 * root.d)
                anchors.rightMargin: Math.round(10 * root.d)
                verticalAlignment: TextInput.AlignVCenter
                text: root.newPresetName
                onTextEdited: root.newPresetName = text
                color: PrinterStyle.text
                font.family: PrinterStyle.fontMain
                font.pixelSize: PrinterStyle.typeCaption
                clip: true

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: parent.text.length === 0
                    text: Translation.tr("Preset name (e.g. Invoices, Thesis)...")
                    color: PrinterStyle.muted
                    font.family: PrinterStyle.fontMain
                    font.pixelSize: PrinterStyle.typeCaption
                }
            }
        }

        PrintButton {
            implicitHeight: Math.round(30 * root.d)
            emphasized: true
            enabled: root.newPresetName.trim().length > 0
            text: Translation.tr("Save")
            onClicked: {
                const nm = root.newPresetName.trim()
                PrinterState.savePrintPreset({
                    id: `custom_${Date.now()}`,
                    name: nm,
                    copies: root.currentCopies,
                    duplexMode: root.currentDuplex,
                    colorMode: root.currentColor,
                    landscape: root.currentLandscape,
                    nup: root.currentNup,
                    fitToPage: root.currentFit
                })
                root.newPresetName = ""
                root.addingPreset = false
            }
        }
    }

    Flow {
        Layout.fillWidth: true
        spacing: Math.round(5 * root.d)

        Repeater {
            model: root.builtInPresets
            delegate: PrintButton {
                required property var modelData
                implicitHeight: Math.round(26 * root.d)
                selected: root.activePresetId === modelData.id
                text: modelData.name
                onClicked: {
                    root.activePresetId = modelData.id
                    root.applyPreset(modelData)
                }
            }
        }

        Repeater {
            model: PrinterState.customPresets
            delegate: Row {
                required property var modelData
                spacing: Math.round(2 * root.d)

                PrintButton {
                    implicitHeight: Math.round(26 * root.d)
                    selected: root.activePresetId === String(modelData.id)
                    text: String(modelData.name)
                    onClicked: {
                        root.activePresetId = String(modelData.id)
                        root.applyPreset(modelData)
                    }
                }

                PrintIconButton {
                    implicitWidth: Math.round(24 * root.d)
                    implicitHeight: Math.round(26 * root.d)
                    iconSize: Math.round(13 * root.d)
                    materialIcon: "close"
                    onClicked: PrinterState.deletePrintPreset(String(modelData.id))
                }
            }
        }
    }
}
