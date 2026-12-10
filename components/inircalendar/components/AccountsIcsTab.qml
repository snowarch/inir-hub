pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

ColumnLayout {
    id: root

    readonly property real d: CalendarStyle.density
    readonly property var icsCalendars: (CalendarState.calendars ?? []).filter(c => c.provider === "ics")

    property string newIcsName: ""
    property string newIcsUrl: ""
    property string newIcsColor: CalendarState.presetColors.length > 2 ? String(CalendarState.presetColors[2].hex) : ""

    spacing: Math.round(10 * root.d)

    StyledText {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: Translation.tr("Subscribe to any public or secret iCal (.ics) URL, including Google Calendar's secret iCal address, holidays, or university schedules.")
        color: CalendarStyle.subtext
        font.family: CalendarStyle.fontMain
        font.pixelSize: CalendarStyle.typeCaption
    }

    Repeater {
        model: root.icsCalendars
        delegate: CalPlate {
            id: feedRow
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: feedCol.implicitHeight + Math.round(16 * root.d)
            radius: CalendarStyle.radiusTile
            color: CalendarStyle.fill

            RowLayout {
                anchors.fill: parent
                anchors.margins: Math.round(8 * root.d)
                spacing: Math.round(10 * root.d)

                Rectangle {
                    width: Math.round(12 * root.d)
                    height: width
                    radius: width / 2
                    color: CalendarStyle.resolveEventColor(feedRow.modelData.color)
                }

                ColumnLayout {
                    id: feedCol
                    Layout.fillWidth: true
                    spacing: Math.round(2 * root.d)

                    StyledText {
                        Layout.fillWidth: true
                        text: String(feedRow.modelData.name || "")
                        color: CalendarStyle.text
                        font.family: CalendarStyle.fontMain
                        font.pixelSize: CalendarStyle.typeLabel
                        font.weight: CalendarStyle.weight(Font.DemiBold)
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: String(feedRow.modelData.error || "").length > 0
                            ? String(feedRow.modelData.error)
                            : String(feedRow.modelData.url || "")
                        color: String(feedRow.modelData.error || "").length > 0 ? CalendarStyle.danger : CalendarStyle.subtext
                        font.family: CalendarStyle.fontMono
                        font.pixelSize: CalendarStyle.typeCaption
                        elide: Text.ElideMiddle
                    }
                }

                CalIconButton {
                    icon: "delete"
                    danger: true
                    size: 28
                    onClicked: CalendarState.removeIcsFeed(feedRow.modelData.id)
                }
            }
        }
    }

    CalPlate {
        Layout.fillWidth: true
        implicitHeight: Math.round(34 * root.d)
        radius: CalendarStyle.radiusRow
        color: CalendarStyle.formPlate

        TextInput {
            id: icsNameInput
            anchors.fill: parent
            anchors.leftMargin: Math.round(10 * root.d)
            anchors.rightMargin: Math.round(10 * root.d)
            verticalAlignment: TextInput.AlignVCenter
            text: root.newIcsName
            color: CalendarStyle.text
            font.family: CalendarStyle.fontMain
            font.pixelSize: CalendarStyle.typeMeta
            onTextChanged: root.newIcsName = text

            StyledText {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                visible: icsNameInput.text.length === 0
                text: Translation.tr("Feed name (e.g. Holidays, Google Read-Only)")
                color: CalendarStyle.muted
                font.family: CalendarStyle.fontMain
                font.pixelSize: CalendarStyle.typeMeta
            }
        }
    }

    CalPlate {
        Layout.fillWidth: true
        implicitHeight: Math.round(34 * root.d)
        radius: CalendarStyle.radiusRow
        color: CalendarStyle.formPlate

        TextInput {
            id: icsUrlInput
            anchors.fill: parent
            anchors.leftMargin: Math.round(10 * root.d)
            anchors.rightMargin: Math.round(10 * root.d)
            verticalAlignment: TextInput.AlignVCenter
            text: root.newIcsUrl
            color: CalendarStyle.text
            font.family: CalendarStyle.fontMono
            font.pixelSize: CalendarStyle.typeCaption
            clip: true
            onTextChanged: root.newIcsUrl = text

            StyledText {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                visible: icsUrlInput.text.length === 0
                text: "https://calendar.google.com/calendar/ical/.../basic.ics"
                color: CalendarStyle.muted
                font.family: CalendarStyle.fontMono
                font.pixelSize: CalendarStyle.typeCaption
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(8 * root.d)

        RowLayout {
            spacing: Math.round(6 * root.d)
            Repeater {
                model: CalendarState.presetColors
                delegate: MouseArea {
                    id: icsSw
                    required property var modelData
                    implicitWidth: Math.round(20 * root.d)
                    implicitHeight: implicitWidth
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.newIcsColor = String(modelData.hex)

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: CalendarStyle.resolveEventColor(icsSw.modelData.hex)
                        border.width: root.newIcsColor === icsSw.modelData.hex ? 2 : 0
                        border.color: CalendarStyle.text
                    }
                }
            }
        }

        Item { Layout.fillWidth: true }

        CalButton {
            primary: true
            compact: true
            icon: "add"
            text: Translation.tr("Subscribe")
            enabled: root.newIcsName.trim().length > 0 && root.newIcsUrl.trim().length > 0
            onClicked: {
                CalendarState.addIcsFeed(root.newIcsName.trim(), root.newIcsUrl.trim(), root.newIcsColor)
                root.newIcsName = ""
                root.newIcsUrl = ""
            }
        }
    }
}
