pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.silknir.core
import qs.modules.silknir.bars

// Expandable System Updates capsule segment backed by iNiR's Updates service.
SilkCapsule {
    id: root

    property var barSurface: null

    readonly property int pending: Updates.available ? Number(Updates.count ?? 0) : 0

    visible: Updates.available
    surfaceId: "updates"
    closedWidth: 74
    openWidth: 300
    openHeight: 168
    bodySource: Qt.resolvedUrl("../../capsules/UpdatesBody.qml")
    hovered: Boolean(root.barSurface && root.barSurface.pointerWithin(root.hitItem))

    Text {
        text: "system_update"
        font.family: SilkStyle.fontIcon
        font.pixelSize: SilkStyle.typeLabel
        color: root.pending > 0 ? SilkStyle.colorAmber : SilkStyle.colorMute
        anchors.verticalCenter: parent.verticalCenter
    }

    Text {
        text: String(root.pending)
        font.family: SilkStyle.fontMono
        font.pixelSize: SilkStyle.typeMeta
        font.weight: root.pending > 0 ? Font.DemiBold : Font.Normal
        color: root.pending > 0 ? SilkStyle.colorSilk : SilkStyle.colorMute
        anchors.verticalCenter: parent.verticalCenter
    }
}
