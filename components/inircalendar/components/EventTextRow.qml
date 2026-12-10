pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import "../state"

// One labelled text field row (single line or notes) used by the event editor.
RowLayout {
    id: root

    property string icon: "notes"
    property string placeholder: ""
    property string value: ""
    property bool multiline: false
    property bool readOnly: false

    signal edited(string text)

    readonly property real d: CalendarStyle.density
    spacing: Math.round(10 * root.d)

    MaterialSymbol {
        Layout.alignment: Qt.AlignTop
        Layout.topMargin: Math.round((root.multiline ? 6 : 8) * root.d)
        text: root.icon
        iconSize: Math.round(18 * root.d)
        color: CalendarStyle.subtext
    }

    CalPlate {
        Layout.fillWidth: true
        implicitHeight: Math.round((root.multiline ? 62 : 34) * root.d)
        radius: CalendarStyle.radiusRow
        color: CalendarStyle.formPlate

        TextInput {
            id: lineInput
            visible: !root.multiline
            anchors.fill: parent
            anchors.leftMargin: Math.round(9 * root.d)
            anchors.rightMargin: Math.round(9 * root.d)
            verticalAlignment: TextInput.AlignVCenter
            readOnly: root.readOnly
            selectByMouse: true
            text: root.value
            color: CalendarStyle.text
            font.family: CalendarStyle.fontMain
            font.pixelSize: CalendarStyle.typeMeta
            clip: true
            onTextChanged: if (!root.multiline) root.edited(text)
        }

        TextEdit {
            id: areaInput
            visible: root.multiline
            anchors.fill: parent
            anchors.margins: Math.round(8 * root.d)
            readOnly: root.readOnly
            selectByMouse: true
            wrapMode: TextEdit.Wrap
            text: root.value
            color: CalendarStyle.text
            font.family: CalendarStyle.fontMain
            font.pixelSize: CalendarStyle.typeMeta
            clip: true
            onTextChanged: if (root.multiline) root.edited(text)
        }

        StyledText {
            anchors.fill: parent
            anchors.leftMargin: Math.round((root.multiline ? 8 : 9) * root.d)
            anchors.topMargin: root.multiline ? Math.round(8 * root.d) : 0
            verticalAlignment: root.multiline ? Text.AlignTop : Text.AlignVCenter
            visible: (root.multiline ? areaInput.text.length : lineInput.text.length) === 0
            text: root.placeholder
            color: CalendarStyle.muted
            font.family: CalendarStyle.fontMain
            font.pixelSize: CalendarStyle.typeMeta
        }
    }
}
