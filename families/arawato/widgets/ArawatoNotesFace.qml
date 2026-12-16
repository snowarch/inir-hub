pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style

ArawatoWidgetFace {
    id: root
    headerTitle: Translation.tr("NOTES")
    headerTrailing: String((ArawatoStyle.cfg?.notes?.items ?? []).length)

    readonly property var notesList: Array.from(ArawatoStyle.cfg?.notes?.items ?? []).slice(0, root.small ? 3 : 6)

    Text {
        visible: root.notesList.length === 0
        Layout.fillWidth: true
        text: Translation.tr("[SCRATCHPAD EMPTY]")
        color: ArawatoStyle.mute
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textSmall
    }

    Repeater {
        model: root.notesList
        delegate: Text {
            required property var modelData
            Layout.fillWidth: true
            text: "▸ " + String(modelData ?? "")
            color: ArawatoStyle.bone
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textSmall
            elide: Text.ElideRight
        }
    }

    Item { Layout.fillHeight: true }
}
