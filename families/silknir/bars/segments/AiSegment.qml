pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.silknir.core
import qs.modules.silknir.bars

// Expandable AI Chat capsule segment backed by iNiR's shared Ai service.
SilkCapsule {
    id: root

    property var barSurface: null

    readonly property int msgCount: Array.isArray(Ai.messageIDs) ? Ai.messageIDs.length : 0

    surfaceId: "ai"
    closedWidth: Ai._pendingRequest ? 96 : 78
    openWidth: 372
    openHeight: 420
    bodySource: Qt.resolvedUrl("../../capsules/AiBody.qml")
    hovered: Boolean(root.barSurface && root.barSurface.pointerWithin(root.hitItem))

    Text {
        text: "auto_awesome"
        font.family: SilkStyle.fontIcon
        font.pixelSize: SilkStyle.typeLabel
        color: Ai._pendingRequest ? SilkStyle.colorCrimson : SilkStyle.colorAmber
        anchors.verticalCenter: parent.verticalCenter
    }

    Text {
        text: Ai._pendingRequest ? Translation.tr("Think") : (root.msgCount > 0 ? ("AI·" + root.msgCount) : "AI")
        font.family: SilkStyle.fontMono
        font.pixelSize: SilkStyle.typeMeta
        color: Ai._pendingRequest ? SilkStyle.colorAmber : (root.msgCount > 0 ? SilkStyle.colorSilk : SilkStyle.colorBone)
        anchors.verticalCenter: parent.verticalCenter
    }
}
