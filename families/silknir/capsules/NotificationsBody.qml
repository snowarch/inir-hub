pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Notifications
import qs.services
import qs.modules.silknir.core

// Lazy-loaded Notifications history capsule body.
// Uses Notifications.{list, unread, markAllRead, discardNotification, discardAllNotifications}.
ColumnLayout {
    id: root

    property var targetScreen: null

    readonly property var notifList: Notifications.list ?? []
    readonly property bool hasItems: root.notifList.length > 0

    Component.onCompleted: {
        Notifications.ensureInitialized()
        if ((Notifications.unread ?? 0) > 0)
            Notifications.markAllRead()
    }

    function urgencyAccent(urgency: int): color {
        if (urgency === NotificationUrgency.Critical) return SilkStyle.colorCrimson
        if (urgency === NotificationUrgency.Low) return SilkStyle.colorMute
        return SilkStyle.colorAmber
    }

    spacing: 8

    // Header row
    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Text {
            text: Translation.tr("Notifications")
            font.family: SilkStyle.fontDisplay
            font.pixelSize: SilkStyle.typeMeta
            color: SilkStyle.colorAmber
        }

        Item { Layout.fillWidth: true }

        Rectangle {
            visible: root.hasItems
            implicitWidth: clearLabel.implicitWidth + 16
            implicitHeight: 22
            radius: SilkStyle.radiusRow
            color: clearMouse.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
            border.width: 1
            border.color: clearMouse.containsMouse ? SilkStyle.colorAmber : SilkStyle.colorThread

            Text {
                id: clearLabel
                anchors.centerIn: parent
                text: Translation.tr("Clear")
                font.family: SilkStyle.fontBody
                font.pixelSize: SilkStyle.typeMicro
                color: SilkStyle.colorBone
            }

            MouseArea {
                id: clearMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Notifications.discardAllNotifications()
            }
        }
    }

    // Empty state
    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: !root.hasItems
        spacing: 6

        Item { Layout.fillHeight: true }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Notifications.silent ? "notifications_off" : "notifications_none"
            font.family: SilkStyle.fontIcon
            font.pixelSize: SilkStyle.typeTitle
            color: SilkStyle.colorMute
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: Notifications.silent
                ? Translation.tr("Notifications muted")
                : Translation.tr("No notifications")
            font.family: SilkStyle.fontBody
            font.pixelSize: SilkStyle.typeMeta
            color: SilkStyle.colorMute
        }

        Item { Layout.fillHeight: true }
    }

    // Scrollable notification list (ListView for on-demand delegates)
    ListView {
        id: listView
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: root.hasItems
        clip: true
        spacing: 7
        model: root.notifList

        delegate: Rectangle {
            id: card
            required property var modelData
            readonly property var cardActions: Array.from(card.modelData?.actions ?? []).filter(
                a => a && String(a.identifier ?? "") !== "default" && String(a.text ?? "").trim().length > 0
            )

            width: listView.width
            implicitHeight: cardCol.implicitHeight + 14
            radius: SilkStyle.radiusCard
            color: cardMouse.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
            border.width: 1
            border.color: cardMouse.containsMouse ? SilkStyle.colorPanelBorder : SilkStyle.colorThread
            clip: true

            MouseArea {
                id: cardMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Notifications.open(card.modelData.notificationId)
            }

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 3
                color: root.urgencyAccent(card.modelData?.urgency ?? NotificationUrgency.Normal)
            }

            ColumnLayout {
                id: cardCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.leftMargin: 11
                anchors.rightMargin: 10
                anchors.topMargin: 7
                spacing: 3

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        Layout.fillWidth: true
                        text: String(card.modelData?.appName ?? "") || Translation.tr("System")
                        font.family: SilkStyle.fontDisplay
                        font.pixelSize: SilkStyle.typeMicro
                        color: SilkStyle.colorBone
                        elide: Text.ElideRight
                    }

                    Text {
                        text: "close"
                        font.family: SilkStyle.fontIcon
                        font.pixelSize: SilkStyle.typeMeta
                        color: dismissMouse.containsMouse ? SilkStyle.colorSilk : SilkStyle.colorMute

                        MouseArea {
                            id: dismissMouse
                            anchors.fill: parent
                            anchors.margins: -4
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Notifications.discardNotification(card.modelData.notificationId)
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: String(card.modelData?.summary ?? "")
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeFootnote
                    font.weight: Font.DemiBold
                    color: SilkStyle.colorSilk
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: String(card.modelData?.body ?? "")
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeFootnote
                    color: SilkStyle.colorMute
                    maximumLineCount: 2
                    wrapMode: Text.WordWrap
                    elide: Text.ElideRight
                }

                Flow {
                    Layout.fillWidth: true
                    Layout.topMargin: 3
                    visible: card.cardActions.length > 0
                    spacing: 6

                    Repeater {
                        model: card.cardActions

                        Rectangle {
                            id: actionChip
                            required property var modelData
                            implicitWidth: actionLbl.implicitWidth + 14
                            implicitHeight: 22
                            radius: SilkStyle.radiusChip
                            color: actionMa.containsMouse ? SilkStyle.fillActive : SilkStyle.fillQuiet
                            border.width: 1
                            border.color: actionMa.containsMouse ? SilkStyle.colorAmber : SilkStyle.colorThread

                            Text {
                                id: actionLbl
                                anchors.centerIn: parent
                                text: String(actionChip.modelData?.text ?? "")
                                font.family: SilkStyle.fontBody
                                font.pixelSize: SilkStyle.typeMicro
                                color: actionMa.containsMouse ? SilkStyle.colorSilk : SilkStyle.colorBone
                            }

                            MouseArea {
                                id: actionMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Notifications.attemptInvokeAction(
                                    card.modelData.notificationId,
                                    String(actionChip.modelData.identifier ?? "")
                                )
                            }
                        }
                    }
                }
            }
        }
    }
}
