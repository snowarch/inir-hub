pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.silknir.core
import qs.modules.silknir.bars

// Expandable Clock capsule segment (DateTime.timeDisplay -> ClockBody mini calendar).
SilkCapsule {
    id: root

    property var barSurface: null

    surfaceId: "clock"
    closedWidth: 112
    openWidth: 278
    openHeight: 278
    bodySource: Qt.resolvedUrl("../../capsules/ClockBody.qml")
    hovered: Boolean(root.barSurface && root.barSurface.pointerWithin(root.hitItem))

    Text {
        text: DateTime.timeDisplay
        font.family: SilkStyle.fontMono
        font.pixelSize: SilkStyle.typeMeta
        font.weight: Font.Medium
        color: SilkStyle.colorAmber
        anchors.verticalCenter: parent.verticalCenter
    }
}
