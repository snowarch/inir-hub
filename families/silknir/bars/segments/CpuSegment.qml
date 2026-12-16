pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.silknir.core

// Compact CPU usage segment. Holds ResourceUsage.keepAlive ONLY while mounted and visible.
SilkActionPill {
    id: root

    minWidth: 86
    onTriggered: SilkState.toggle("resources")

    readonly property bool live: root.visible && SilkState.worn
    readonly property int pct: Math.round(Math.max(0, Math.min(1, Number(ResourceUsage.cpuUsage ?? 0))) * 100)

    function _syncKeepAlive(): void {
        if (root.live) ResourceUsage.keepAlive(root)
        else ResourceUsage.releaseKeepAlive(root)
    }

    onLiveChanged: root._syncKeepAlive()
    Component.onCompleted: root._syncKeepAlive()
    Component.onDestruction: ResourceUsage.releaseKeepAlive(root)

    Text {
        text: "speed"
        font.family: SilkStyle.fontIcon
        font.pixelSize: SilkStyle.typeLabel
        color: root.pct >= 85 ? SilkStyle.colorCrimson : SilkStyle.colorAmber
        anchors.verticalCenter: parent.verticalCenter
    }

    Text {
        text: Translation.tr("CPU") + " " + root.pct + "%"
        font.family: SilkStyle.fontMono
        font.pixelSize: SilkStyle.typeMeta
        color: root.pct >= 85 ? SilkStyle.colorCrimson : SilkStyle.colorBone
        anchors.verticalCenter: parent.verticalCenter
    }
}
