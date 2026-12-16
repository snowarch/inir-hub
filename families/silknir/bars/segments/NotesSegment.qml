pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.silknir.core
import qs.modules.silknir.bars

// Expandable Quick Notes capsule segment persisted in SilkConfig.notesItems.
SilkCapsule {
    id: root

    property var barSurface: null

    readonly property int count: (SilkConfig.notesItems ?? []).length

    surfaceId: "notes"
    closedWidth: 74
    openWidth: 320
    openHeight: 280
    bodySource: Qt.resolvedUrl("../../capsules/NotesBody.qml")
    hovered: Boolean(root.barSurface && root.barSurface.pointerWithin(root.hitItem))

    Text {
        text: "sticky_note_2"
        font.family: SilkStyle.fontIcon
        font.pixelSize: SilkStyle.typeLabel
        color: root.count > 0 ? SilkStyle.colorAmber : SilkStyle.colorBone
        anchors.verticalCenter: parent.verticalCenter
    }

    Text {
        text: String(root.count)
        font.family: SilkStyle.fontMono
        font.pixelSize: SilkStyle.typeMeta
        color: root.count > 0 ? SilkStyle.colorSilk : SilkStyle.colorMute
        anchors.verticalCenter: parent.verticalCenter
    }
}
