pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

RowLayout {
    id: root

    property bool writable: true
    property bool allDay: false
    property bool expanded: false
    property string dateSummary: ""
    property string startDate: ""
    property string startTime: ""
    property string endDate: ""
    property string endTime: ""

    signal toggleExpanded()
    signal startDateEdited(string value)
    signal startTimeEdited(string value)
    signal endDateEdited(string value)
    signal endTimeEdited(string value)
    signal quickDuration(int minutes)

    readonly property real d: CalendarStyle.density
    spacing: Math.round(10 * root.d)

    MaterialSymbol {
        Layout.alignment: Qt.AlignTop
        Layout.topMargin: Math.round(5 * root.d)
        text: "schedule"
        iconSize: Math.round(18 * root.d)
        color: CalendarStyle.subtext
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: Math.round(6 * root.d)

        MouseArea {
            id: summaryBtn
            Layout.fillWidth: true
            implicitHeight: Math.round(30 * root.d)
            hoverEnabled: true
            cursorShape: root.writable ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: if (root.writable) root.toggleExpanded()

            CalSquircle {
                anchors.fill: parent
                radius: CalendarStyle.radiusRow
                color: summaryBtn.containsMouse && root.writable ? CalendarStyle.fillHover : CalendarStyle.fill

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(9 * root.d)
                    anchors.rightMargin: Math.round(8 * root.d)

                    StyledText {
                        Layout.fillWidth: true
                        text: root.dateSummary
                        color: CalendarStyle.text
                        font.family: CalendarStyle.fontMain
                        font.pixelSize: CalendarStyle.typeMeta
                        font.weight: CalendarStyle.weight(Font.Medium)
                        elide: Text.ElideRight
                    }

                    MaterialSymbol {
                        visible: root.writable
                        text: root.expanded ? "expand_less" : "edit"
                        iconSize: Math.round(15 * root.d)
                        color: CalendarStyle.subtext
                    }
                }
            }
        }

        ColumnLayout {
            visible: root.expanded && root.writable
            Layout.fillWidth: true
            spacing: Math.round(6 * root.d)

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                CalPlate {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(32 * root.d)
                    radius: CalendarStyle.radiusRow
                    color: CalendarStyle.formPlate
                    TextInput {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(8 * root.d)
                        anchors.rightMargin: Math.round(8 * root.d)
                        verticalAlignment: TextInput.AlignVCenter
                        selectByMouse: true
                        text: root.startDate
                        color: CalendarStyle.text
                        font.family: CalendarStyle.fontMono
                        font.pixelSize: CalendarStyle.typeCaption
                        onTextEdited: root.startDateEdited(text)
                    }
                }

                CalPlate {
                    visible: !root.allDay
                    Layout.preferredWidth: Math.round(68 * root.d)
                    implicitHeight: Math.round(32 * root.d)
                    radius: CalendarStyle.radiusRow
                    color: CalendarStyle.formPlate
                    TextInput {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(8 * root.d)
                        anchors.rightMargin: Math.round(8 * root.d)
                        verticalAlignment: TextInput.AlignVCenter
                        selectByMouse: true
                        text: root.startTime
                        color: CalendarStyle.text
                        font.family: CalendarStyle.fontMono
                        font.pixelSize: CalendarStyle.typeCaption
                        onTextEdited: root.startTimeEdited(text)
                    }
                }

                StyledText { text: "–"; color: CalendarStyle.muted; font.pixelSize: CalendarStyle.typeMeta }

                CalPlate {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(32 * root.d)
                    radius: CalendarStyle.radiusRow
                    color: CalendarStyle.formPlate
                    TextInput {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(8 * root.d)
                        anchors.rightMargin: Math.round(8 * root.d)
                        verticalAlignment: TextInput.AlignVCenter
                        selectByMouse: true
                        text: root.endDate
                        color: CalendarStyle.text
                        font.family: CalendarStyle.fontMono
                        font.pixelSize: CalendarStyle.typeCaption
                        onTextEdited: root.endDateEdited(text)
                    }
                }

                CalPlate {
                    visible: !root.allDay
                    Layout.preferredWidth: Math.round(68 * root.d)
                    implicitHeight: Math.round(32 * root.d)
                    radius: CalendarStyle.radiusRow
                    color: CalendarStyle.formPlate
                    TextInput {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(8 * root.d)
                        anchors.rightMargin: Math.round(8 * root.d)
                        verticalAlignment: TextInput.AlignVCenter
                        selectByMouse: true
                        text: root.endTime
                        color: CalendarStyle.text
                        font.family: CalendarStyle.fontMono
                        font.pixelSize: CalendarStyle.typeCaption
                        onTextEdited: root.endTimeEdited(text)
                    }
                }
            }

            RowLayout {
                visible: !root.allDay
                spacing: Math.round(5 * root.d)
                Repeater {
                    model: [
                        { label: "30m", mins: 30 },
                        { label: "1h", mins: 60 },
                        { label: "2h", mins: 120 }
                    ]
                    delegate: CalButton {
                        required property var modelData
                        compact: true
                        text: modelData.label
                        onClicked: root.quickDuration(modelData.mins)
                    }
                }
            }
        }
    }
}
