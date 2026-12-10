pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

ColumnLayout {
    id: root

    readonly property real d: CalendarStyle.density
    readonly property var localCalendars: (CalendarState.calendars ?? []).filter(c => c.provider === "local")

    property string newCalName: ""
    property string newCalColor: CalendarState.presetColors.length > 0 ? String(CalendarState.presetColors[0].hex) : ""
    property string icsFilePath: ""

    spacing: Math.round(10 * root.d)

    Repeater {
        model: root.localCalendars
        delegate: CalPlate {
            id: lRow
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: Math.round(42 * root.d)
            radius: CalendarStyle.radiusTile
            color: CalendarStyle.fill

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Math.round(10 * root.d)
                anchors.rightMargin: Math.round(8 * root.d)
                spacing: Math.round(10 * root.d)

                Rectangle {
                    width: Math.round(12 * root.d)
                    height: width
                    radius: width / 2
                    color: CalendarStyle.resolveEventColor(lRow.modelData.color)
                }

                StyledText {
                    Layout.fillWidth: true
                    text: String(lRow.modelData.name || "")
                    color: CalendarStyle.text
                    font.family: CalendarStyle.fontMain
                    font.pixelSize: CalendarStyle.typeLabel
                    font.weight: CalendarStyle.weight(Font.Medium)
                }

                CalIconButton {
                    visible: root.localCalendars.length > 1
                    icon: "delete"
                    danger: true
                    size: 28
                    onClicked: CalendarState.deleteLocalCalendar(lRow.modelData.id)
                }
            }
        }
    }

    StyledText {
        text: Translation.tr("Add local calendar")
        color: CalendarStyle.subtext
        font.family: CalendarStyle.fontLabel
        font.pixelSize: CalendarStyle.typeCaption
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(8 * root.d)

        CalPlate {
            Layout.fillWidth: true
            implicitHeight: Math.round(34 * root.d)
            radius: CalendarStyle.radiusRow
            color: CalendarStyle.formPlate

            TextInput {
                id: newCalInput
                anchors.fill: parent
                anchors.leftMargin: Math.round(10 * root.d)
                anchors.rightMargin: Math.round(10 * root.d)
                verticalAlignment: TextInput.AlignVCenter
                text: root.newCalName
                color: CalendarStyle.text
                font.family: CalendarStyle.fontMain
                font.pixelSize: CalendarStyle.typeMeta
                onTextChanged: root.newCalName = text

                StyledText {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    visible: newCalInput.text.length === 0
                    text: Translation.tr("Calendar name (e.g. Work, University)")
                    color: CalendarStyle.muted
                    font.family: CalendarStyle.fontMain
                    font.pixelSize: CalendarStyle.typeMeta
                }
            }
        }

        CalButton {
            primary: true
            compact: true
            icon: "add"
            text: Translation.tr("Add")
            enabled: root.newCalName.trim().length > 0
            onClicked: {
                CalendarState.saveLocalCalendar("", root.newCalName.trim(), root.newCalColor)
                root.newCalName = ""
            }
        }
    }

    RowLayout {
        spacing: Math.round(6 * root.d)
        Repeater {
            model: CalendarState.presetColors
            delegate: MouseArea {
                id: swatch
                required property var modelData
                implicitWidth: Math.round(22 * root.d)
                implicitHeight: implicitWidth
                cursorShape: Qt.PointingHandCursor
                onClicked: root.newCalColor = String(modelData.hex)

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: CalendarStyle.resolveEventColor(swatch.modelData.hex)
                    border.width: root.newCalColor === swatch.modelData.hex ? 2 : 0
                    border.color: CalendarStyle.text
                }
            }
        }
    }

    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: CalendarStyle.hairline; opacity: 0.5 }

    StyledText {
        text: Translation.tr("Import or export .ics file")
        color: CalendarStyle.subtext
        font.family: CalendarStyle.fontLabel
        font.pixelSize: CalendarStyle.typeCaption
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(8 * root.d)

        CalPlate {
            Layout.fillWidth: true
            implicitHeight: Math.round(34 * root.d)
            radius: CalendarStyle.radiusRow
            color: CalendarStyle.formPlate

            TextInput {
                id: icsPathInput
                anchors.fill: parent
                anchors.leftMargin: Math.round(10 * root.d)
                anchors.rightMargin: Math.round(10 * root.d)
                verticalAlignment: TextInput.AlignVCenter
                text: root.icsFilePath
                color: CalendarStyle.text
                font.family: CalendarStyle.fontMono
                font.pixelSize: CalendarStyle.typeCaption
                clip: true
                onTextChanged: root.icsFilePath = text

                StyledText {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    visible: icsPathInput.text.length === 0
                    text: "~/calendar-backup.ics"
                    color: CalendarStyle.muted
                    font.family: CalendarStyle.fontMono
                    font.pixelSize: CalendarStyle.typeCaption
                }
            }
        }

        CalButton {
            compact: true
            text: Translation.tr("Import")
            enabled: root.icsFilePath.trim().length > 0
            onClicked: CalendarState.importIcsFile(root.icsFilePath.trim(), root.localCalendars.length > 0 ? root.localCalendars[0].id : "local_personal")
        }

        CalButton {
            compact: true
            text: Translation.tr("Export")
            enabled: root.icsFilePath.trim().length > 0
            onClicked: CalendarState.exportIcsFile(root.icsFilePath.trim(), "")
        }
    }
}
