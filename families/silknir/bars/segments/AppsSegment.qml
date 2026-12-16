pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.silknir.core

// Compact App Drawer / Overview trigger segment.
SilkActionPill {
    id: root

    active: SilkState.drawerOpen
    minWidth: 82
    onTriggered: SilkState.toggle("drawer")

    Text {
        text: "apps"
        font.family: SilkStyle.fontIcon
        font.pixelSize: SilkStyle.typeLabel
        color: root.active ? SilkStyle.colorAmber : SilkStyle.colorSilk
        anchors.verticalCenter: parent.verticalCenter
    }

    Text {
        text: Translation.tr("Apps")
        font.family: SilkStyle.fontDisplay
        font.pixelSize: SilkStyle.typeMeta
        color: root.active ? SilkStyle.colorSilk : SilkStyle.colorBone
        anchors.verticalCenter: parent.verticalCenter
    }
}
