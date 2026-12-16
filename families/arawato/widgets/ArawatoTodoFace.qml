pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style

ArawatoWidgetFace {
    id: root
    headerTitle: Translation.tr("TASKS")
    headerTrailing: String((Todo.list ?? []).filter(t => !t?.done).length)

    readonly property var items: Array.isArray(Todo.list) ? Todo.list.slice(0, root.small ? 3 : 6) : []

    Text {
        visible: root.items.length === 0
        Layout.fillWidth: true
        text: Translation.tr("[NO PENDING TASKS]")
        color: ArawatoStyle.mute
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textSmall
    }

    Repeater {
        model: root.items
        delegate: RowLayout {
            id: todoRow
            required property var modelData
            required property int index
            readonly property bool done: Boolean(modelData?.done)
            Layout.fillWidth: true
            spacing: 5

            Text {
                text: todoRow.done ? "[✓]" : "[ ]"
                color: todoRow.done ? ArawatoStyle.ok : ArawatoStyle.crimson
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
                font.bold: true
            }
            Text {
                Layout.fillWidth: true
                text: String(todoRow.modelData?.content ?? "")
                color: todoRow.done ? ArawatoStyle.mute : ArawatoStyle.bone
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
                font.strikeout: todoRow.done
                elide: Text.ElideRight
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: todoRow.done ? Todo.markUnfinished(todoRow.index) : Todo.markDone(todoRow.index)
            }
        }
    }

    Item { Layout.fillHeight: true }
}
