pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common.functions
import qs.modules.shared.background.widgets
import qs.modules.silknir.core

// Selected desktop widget quick inspector (lock, hide, plate, border, size class, scale %) for SilkWidgetEdit.
// Uses percent scale (50..200, default 100) matching AbstractBackgroundWidget.qml.
Rectangle {
    id: root

    required property string selectedOutput
    required property string selectedKey
    required property var selectedSizes
    required property string selectedSizeClass
    required property real selectedScale
    required property bool selectedLocked
    required property bool selectedPlated
    required property bool selectedBordered

    visible: root.selectedKey.length > 0
    implicitHeight: inspectorCol.implicitHeight + 16
    radius: SilkStyle.radiusRow
    color: SilkStyle.fillQuiet
    border.width: 1
    border.color: ColorUtils.applyAlpha(SilkStyle.colorAmber, 0.52)

    ColumnLayout {
        id: inspectorCol
        anchors.fill: parent
        anchors.margins: 8
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                Layout.fillWidth: true
                text: DesktopWidgetRegistry.displayName(root.selectedKey)
                elide: Text.ElideRight
                font.family: SilkStyle.fontBody
                font.pixelSize: SilkStyle.typeMeta
                font.weight: Font.DemiBold
                color: SilkStyle.colorAmber
            }

            Rectangle {
                implicitWidth: 26
                implicitHeight: 24
                radius: SilkStyle.radiusChip
                color: root.selectedLocked ? SilkStyle.fillActive : SilkStyle.fillQuiet
                border.width: 1
                border.color: root.selectedLocked ? SilkStyle.colorAmber : SilkStyle.colorThread

                Text {
                    anchors.centerIn: parent
                    text: root.selectedLocked ? "lock" : "lock_open"
                    font.family: SilkStyle.fontIcon
                    font.pixelSize: SilkStyle.typeMeta
                    color: SilkStyle.colorSilk
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: DesktopWidgetLayout.setValue(
                        root.selectedOutput,
                        root.selectedKey,
                        "locked",
                        !root.selectedLocked
                    )
                }
            }

            Rectangle {
                implicitWidth: 26
                implicitHeight: 24
                radius: SilkStyle.radiusChip
                color: removeMouse.containsMouse ? ColorUtils.applyAlpha(SilkStyle.colorCrimson, 0.28) : SilkStyle.fillQuiet
                border.width: 1
                border.color: removeMouse.containsMouse ? SilkStyle.colorCrimson : SilkStyle.colorThread

                Text {
                    anchors.centerIn: parent
                    text: "visibility_off"
                    font.family: SilkStyle.fontIcon
                    font.pixelSize: SilkStyle.typeMeta
                    color: SilkStyle.colorSilk
                }

                MouseArea {
                    id: removeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        DesktopWidgetLayout.setGloballyEnabled(root.selectedKey, false)
                        GlobalStates.selectedDesktopWidget = ""
                    }
                }
            }
        }

        // Size class pills
        RowLayout {
            Layout.fillWidth: true
            visible: root.selectedSizes.length > 1
            spacing: 6

            Repeater {
                model: root.selectedSizes

                Rectangle {
                    id: sizePill
                    required property var modelData
                    readonly property string sizeId: String(sizePill.modelData)
                    readonly property bool active: root.selectedSizeClass === sizePill.sizeId

                    Layout.fillWidth: true
                    implicitHeight: 24
                    radius: SilkStyle.radiusChip
                    color: sizePill.active ? SilkStyle.fillActive : SilkStyle.fillQuiet
                    border.width: 1
                    border.color: sizePill.active ? SilkStyle.colorAmber : SilkStyle.colorThread

                    Text {
                        anchors.centerIn: parent
                        text: sizePill.sizeId
                        font.family: SilkStyle.fontMono
                        font.pixelSize: SilkStyle.typeMicro
                        color: sizePill.active ? SilkStyle.colorSilk : SilkStyle.colorBone
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: DesktopWidgetLayout.setValue(
                            root.selectedOutput,
                            root.selectedKey,
                            "sizeClass",
                            sizePill.sizeId
                        )
                    }
                }
            }
        }

        // Plate & border toggles
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 24
                radius: SilkStyle.radiusChip
                color: root.selectedPlated ? SilkStyle.fillActive : SilkStyle.fillQuiet
                border.width: 1
                border.color: root.selectedPlated ? SilkStyle.colorAmber : SilkStyle.colorThread

                Text {
                    anchors.centerIn: parent
                    text: Translation.tr("Plate")
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeMicro
                    color: root.selectedPlated ? SilkStyle.colorSilk : SilkStyle.colorBone
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const next = !root.selectedPlated
                        DesktopWidgetLayout.setValues(
                            root.selectedOutput,
                            root.selectedKey,
                            next ? ({ showBackground: true, backgroundOpacity: 0.16 }) : ({ showBackground: false })
                        )
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 24
                radius: SilkStyle.radiusChip
                color: root.selectedBordered ? SilkStyle.fillActive : SilkStyle.fillQuiet
                border.width: 1
                border.color: root.selectedBordered ? SilkStyle.colorAmber : SilkStyle.colorThread

                Text {
                    anchors.centerIn: parent
                    text: Translation.tr("Border")
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeMicro
                    color: root.selectedBordered ? SilkStyle.colorSilk : SilkStyle.colorBone
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: DesktopWidgetLayout.setValue(
                        root.selectedOutput,
                        root.selectedKey,
                        "showBorder",
                        !root.selectedBordered
                    )
                }
            }
        }

        // Scale steppers (50%..200%, step 10%)
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                text: Translation.tr("Scale")
                font.family: SilkStyle.fontBody
                font.pixelSize: SilkStyle.typeFootnote
                color: SilkStyle.colorMute
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                implicitWidth: 26
                implicitHeight: 22
                radius: SilkStyle.radiusChip
                color: SilkStyle.fillQuiet
                border.width: 1
                border.color: SilkStyle.colorThread

                Text {
                    anchors.centerIn: parent
                    text: "-"
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeMeta
                    color: SilkStyle.colorSilk
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const next = Math.max(50, Math.round(root.selectedScale - 10))
                        DesktopWidgetLayout.setValue(root.selectedOutput, root.selectedKey, "widgetScale", next)
                    }
                }
            }

            Text {
                text: Math.round(root.selectedScale) + "%"
                font.family: SilkStyle.fontMono
                font.pixelSize: SilkStyle.typeFootnote
                color: SilkStyle.colorSilk
            }

            Rectangle {
                implicitWidth: 26
                implicitHeight: 22
                radius: SilkStyle.radiusChip
                color: SilkStyle.fillQuiet
                border.width: 1
                border.color: SilkStyle.colorThread

                Text {
                    anchors.centerIn: parent
                    text: "+"
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeMeta
                    color: SilkStyle.colorSilk
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const next = Math.min(200, Math.round(root.selectedScale + 10))
                        DesktopWidgetLayout.setValue(root.selectedOutput, root.selectedKey, "widgetScale", next)
                    }
                }
            }
        }
    }
}
