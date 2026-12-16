pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.silknir.core
import qs.modules.silknir.bars

// Expandable Notifications capsule segment (bell + unread badge -> NotificationsBody).
SilkCapsule {
    id: root

    property var barSurface: null

    surfaceId: "notifications"
    closedWidth: 96
    openWidth: 324
    openHeight: 274
    bodySource: Qt.resolvedUrl("../../capsules/NotificationsBody.qml")
    hovered: Boolean(root.barSurface && root.barSurface.pointerWithin(root.hitItem))

    Text {
        text: Notifications.silent ? "notifications_off" : "notifications"
        font.family: SilkStyle.fontIcon
        font.pixelSize: SilkStyle.typeLabel
        color: Notifications.silent ? SilkStyle.colorCrimson : SilkStyle.colorAmber
        anchors.verticalCenter: parent.verticalCenter
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: Math.max(18, unreadLabel.implicitWidth + 8)
        implicitHeight: 18
        radius: 9
        color: (Notifications.unread ?? 0) > 0 ? SilkStyle.colorCrimson : SilkStyle.fillHover

        Text {
            id: unreadLabel
            anchors.centerIn: parent
            text: String(Notifications.unread ?? 0)
            font.family: SilkStyle.fontMono
            font.pixelSize: SilkStyle.typeMicro
            font.weight: Font.DemiBold
            color: (Notifications.unread ?? 0) > 0 ? SilkStyle.colorSilk : SilkStyle.colorMute
        }
    }
}
