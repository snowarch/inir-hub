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
    property string category: "all"
    property string filterText: ""

    readonly property var filteredOptions: {
        const list = PrinterState.printerOptions ?? []
        const q = root.filterText.trim().toLowerCase()
        return list.filter(o => {
            if (root.category !== "all" && String(o.category ?? "other") !== root.category)
                return false
            if (q.length === 0) return true
            return String(o.label || "").toLowerCase().indexOf(q) >= 0
                || String(o.key || "").toLowerCase().indexOf(q) >= 0
        })
    }

    spacing: Math.round(10 * root.d)

    // Scope switch row (User vs System Polkit) + Reset
    PrintSettingRow {
        visible: root.printer !== null
        glyph: "shield"
        title: Translation.tr("Apply system-wide (PolicyKit)")
        subtitle: PrinterState.optionScope === "system"
            ? Translation.tr("Saves as CUPS system default for all users")
            : Translation.tr("Saves instantly for your user only")
        checked: PrinterState.optionScope === "system"
        onToggled: PrinterState.optionScope = PrinterState.optionScope === "system" ? "user" : "system"

        PrintButton {
            implicitHeight: Math.round(28 * root.d)
            enabled: root.printer !== null && !PrinterState.busyAction
            text: Translation.tr("Reset")
            onClicked: PrinterState.resetPrinterOptions(root.printer.name)
        }
    }

    // Category tabs + search
    RowLayout {
        visible: root.printer !== null
        Layout.fillWidth: true
        spacing: Math.round(6 * root.d)

        Repeater {
            model: [
                { id: "all", label: Translation.tr("All") },
                { id: "paper", label: Translation.tr("Paper") },
                { id: "quality", label: Translation.tr("Quality") },
                { id: "color", label: Translation.tr("Color") }
            ]
            delegate: PrintButton {
                required property var modelData
                implicitHeight: Math.round(30 * root.d)
                selected: root.category === modelData.id
                text: modelData.label
                onClicked: root.category = modelData.id
            }
        }

        PrintPlate {
            Layout.fillWidth: true
            implicitHeight: Math.round(30 * root.d)
            radius: PrinterStyle.radiusRow
            color: PrinterStyle.formPlate

            TextInput {
                anchors.fill: parent
                anchors.leftMargin: Math.round(10 * root.d)
                anchors.rightMargin: Math.round(10 * root.d)
                verticalAlignment: TextInput.AlignVCenter
                text: root.filterText
                onTextEdited: root.filterText = text
                color: PrinterStyle.text
                font.family: PrinterStyle.fontMain
                font.pixelSize: PrinterStyle.typeCaption
                clip: true

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: parent.text.length === 0
                    text: Translation.tr("Search...")
                    color: PrinterStyle.muted
                    font.family: PrinterStyle.fontMain
                    font.pixelSize: PrinterStyle.typeCaption
                }
            }
        }
    }

    // Empty / Loading / No printer state
    PrintPlate {
        visible: root.printer === null || PrinterState.optionsLoading || root.filteredOptions.length === 0
        Layout.fillWidth: true
        implicitHeight: Math.round(110 * root.d)
        radius: PrinterStyle.radiusCard
        color: PrinterStyle.formPlate

        StyledText {
            anchors.centerIn: parent
            text: root.printer === null
                ? Translation.tr("Connect a printer first to configure PPD options.")
                : (PrinterState.optionsLoading ? Translation.tr("Reading PPD capabilities...") : Translation.tr("No options in this category."))
            color: PrinterStyle.subtext
            font.family: PrinterStyle.fontMain
            font.pixelSize: PrinterStyle.typeMeta
        }
    }

    // Options Cards
    ColumnLayout {
        visible: root.printer !== null && !PrinterState.optionsLoading && root.filteredOptions.length > 0
        Layout.fillWidth: true
        spacing: Math.round(8 * root.d)

        Repeater {
            model: root.filteredOptions

            delegate: PrintPlate {
                id: optCard
                required property var modelData
                readonly property bool isNum: Boolean(optCard.modelData.isNumeric)
                readonly property int curNum: parseInt(String(optCard.modelData.current ?? "0"), 10) || 0
                readonly property int minNum: Number(optCard.modelData.minVal ?? -25)
                readonly property int maxNum: Number(optCard.modelData.maxVal ?? 25)

                Layout.fillWidth: true
                implicitHeight: innerCol.implicitHeight + Math.round(20 * root.d)
                radius: PrinterStyle.radiusTile
                color: PrinterStyle.formPlate

                ColumnLayout {
                    id: innerCol
                    width: parent.width - Math.round(24 * root.d)
                    x: Math.round(12 * root.d)
                    y: Math.round(10 * root.d)
                    spacing: Math.round(7 * root.d)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(8 * root.d)

                        StyledText {
                            Layout.fillWidth: true
                            text: String(optCard.modelData.label || optCard.modelData.key)
                            color: PrinterStyle.text
                            font.family: PrinterStyle.fontMain
                            font.pixelSize: PrinterStyle.typeMeta
                            font.weight: PrinterStyle.weight(Font.DemiBold)
                        }

                        Row {
                            visible: optCard.isNum
                            spacing: Math.round(4 * root.d)

                            PrintIconButton {
                                implicitWidth: Math.round(28 * root.d)
                                implicitHeight: Math.round(28 * root.d)
                                iconSize: Math.round(15 * root.d)
                                quiet: false
                                materialIcon: "remove"
                                enabled: !PrinterState.busyAction && optCard.curNum > optCard.minNum
                                onClicked: PrinterState.setPrinterOption(root.printer.name, String(optCard.modelData.key), String(Math.max(optCard.minNum, optCard.curNum - 5)))
                            }

                            StyledText {
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.round(34 * root.d)
                                horizontalAlignment: Text.AlignHCenter
                                text: String(optCard.curNum)
                                color: PrinterStyle.accent
                                font.family: PrinterStyle.fontNumbers
                                font.pixelSize: PrinterStyle.typeBody
                                font.weight: PrinterStyle.weight(Font.Bold)
                            }

                            PrintIconButton {
                                implicitWidth: Math.round(28 * root.d)
                                implicitHeight: Math.round(28 * root.d)
                                iconSize: Math.round(15 * root.d)
                                quiet: false
                                materialIcon: "add"
                                enabled: !PrinterState.busyAction && optCard.curNum < optCard.maxNum
                                onClicked: PrinterState.setPrinterOption(root.printer.name, String(optCard.modelData.key), String(Math.min(optCard.maxNum, optCard.curNum + 5)))
                            }

                            PrintButton {
                                visible: optCard.curNum !== 0 && optCard.minNum <= 0 && optCard.maxNum >= 0
                                implicitHeight: Math.round(28 * root.d)
                                enabled: !PrinterState.busyAction
                                text: "0"
                                onClicked: PrinterState.setPrinterOption(root.printer.name, String(optCard.modelData.key), "0")
                            }
                        }

                        StyledText {
                            visible: !optCard.isNum
                            text: String(optCard.modelData.currentLabel || optCard.modelData.current || "")
                            color: PrinterStyle.accent
                            font.family: PrinterStyle.fontMain
                            font.pixelSize: PrinterStyle.typeCaption
                            font.weight: PrinterStyle.weight(Font.Bold)
                        }
                    }

                    Flow {
                        visible: !optCard.isNum
                        Layout.fillWidth: true
                        spacing: Math.round(5 * root.d)

                        Repeater {
                            model: (optCard.modelData.values ?? []).slice(0, 14)
                            delegate: PrintButton {
                                required property string modelData
                                required property int index
                                readonly property bool isCur: modelData === String(optCard.modelData.current ?? "")
                                readonly property var labels: optCard.modelData.valueLabels ?? []
                                implicitHeight: Math.round(28 * root.d)
                                selected: isCur
                                enabled: !PrinterState.busyAction && root.printer !== null
                                text: index < labels.length ? String(labels[index]) : modelData
                                onClicked: PrinterState.setPrinterOption(root.printer.name, String(optCard.modelData.key), modelData)
                            }
                        }
                    }
                }
            }
        }
    }
}
