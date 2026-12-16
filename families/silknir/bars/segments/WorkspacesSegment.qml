pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.silknir.core

// Portable multi-compositor inline Workspaces strip (Niri / Umbriel / Hyprland via NiriService).
SilkActionPill {
    id: root

    clickable: false
    minWidth: 72

    readonly property string screenName: String(root.targetScreen?.name ?? "")
    readonly property var outputWorkspaces: {
        const all = NiriService.allWorkspaces ?? []
        if (root.screenName.length === 0) return all
        const filtered = all.filter(w => w && String(w.output ?? "") === root.screenName)
        return filtered.length > 0 ? filtered : all
    }

    Repeater {
        model: root.outputWorkspaces
        delegate: Rectangle {
            id: wsChip
            required property var modelData
            required property int index

            readonly property bool isActive: Boolean(wsChip.modelData?.is_focused || wsChip.modelData?.is_active)
            readonly property bool isUrgent: Boolean(wsChip.modelData?.is_urgent)
            readonly property color wsAccent: SilkStyle.workspaceAccent(Number(wsChip.modelData?.idx ?? wsChip.index))

            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: Math.max(20, wsLbl.implicitWidth + 10)
            implicitHeight: 22
            radius: SilkStyle.radiusChip
            color: wsChip.isActive
                ? SilkStyle.fillActive
                : (wsMa.containsMouse ? SilkStyle.fillHover : "transparent")
            border.width: wsChip.isActive || wsChip.isUrgent ? 1 : 0
            border.color: wsChip.isUrgent ? SilkStyle.colorCrimson : wsChip.wsAccent

            Text {
                id: wsLbl
                anchors.centerIn: parent
                text: String(wsChip.modelData?.idx ?? (wsChip.index + 1))
                font.family: SilkStyle.fontMono
                font.pixelSize: SilkStyle.typeMicro
                font.weight: wsChip.isActive ? Font.DemiBold : Font.Normal
                color: wsChip.isActive ? SilkStyle.colorAmber : SilkStyle.colorBone
            }

            MouseArea {
                id: wsMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (wsChip.modelData?.id !== undefined)
                        NiriService.switchToWorkspaceById(wsChip.modelData.id)
                }
            }
        }
    }
}
