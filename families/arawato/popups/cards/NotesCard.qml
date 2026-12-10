pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.arawato.style
import qs.modules.arawato.state
ColumnLayout {
    id: root
    spacing: 6
    readonly property var items: Array.from(ArawatoStyle.cfg?.notes?.items ?? [])

    Repeater {
        model: root.items
        delegate: RowLayout {
            required property string modelData
            required property int index
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: "• " + modelData
                color: ArawatoStyle.bone
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textUi
                elide: Text.ElideRight
            }
            Text {
                text: "[×]"
                color: ArawatoStyle.crimson
                font.family: ArawatoStyle.fontUi
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const next = root.items.slice()
                        next.splice(index, 1)
                        ArawatoStyle.setConfigValue("notes.items", next)
                    }
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        height: 26
        color: ArawatoStyle.carbon
        border.width: 1
        border.color: ArawatoStyle.crimsonDim

        TextInput {
            id: noteInput
            anchors.fill: parent
            anchors.margins: 5
            color: ArawatoStyle.bone
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textUi
            clip: true
            Keys.onReturnPressed: {
                const val = text.trim()
                if (val.length > 0) {
                    ArawatoStyle.setConfigValue("notes.items", root.items.concat([val]))
                    text = ""
                }
            }
        }
    }
}
