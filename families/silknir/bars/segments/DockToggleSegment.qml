pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.silknir.core

// Quick SilkDock on/off toggle segment.
SilkActionPill {
    id: root

    // Toggle mode: reflects whether the on-demand dock is open; dodge/always: reflects dockEnabled.
    readonly property bool dockOn: SilkConfig.dockToggleMode ? SilkState.dockOpen : SilkConfig.dockEnabled

    active: root.dockOn
    minWidth: 78
    onTriggered: SilkState.activateDock()

    Text {
        text: "dock_to_bottom"
        font.family: SilkStyle.fontIcon
        font.pixelSize: SilkStyle.typeLabel
        color: root.dockOn ? SilkStyle.colorAmber : SilkStyle.colorMute
        anchors.verticalCenter: parent.verticalCenter
    }

    Text {
        text: Translation.tr("Dock")
        font.family: SilkStyle.fontDisplay
        font.pixelSize: SilkStyle.typeMeta
        color: root.dockOn ? SilkStyle.colorSilk : SilkStyle.colorBone
        anchors.verticalCenter: parent.verticalCenter
    }
}
