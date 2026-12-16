pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style

Rectangle {
    id: root

    readonly property int maxItems: Math.max(5, Number(ArawatoStyle.cfg?.quickPanel?.maxNotifsHistory ?? 40))
    readonly property var notifList: Array.from(Notifications.list ?? []).slice(0, maxItems)
    readonly property int totalCount: Notifications.list?.length ?? 0

    function fmtTime(ts: real): string {
        if (!ts || !Number.isFinite(ts)) return ""
        const d = new Date(ts > 1e12 ? ts : ts * 1000)
        return Qt.formatTime(d, "HH:mm")
    }

    implicitHeight: notifCol.implicitHeight + 14
    color: ArawatoStyle.carbon
    border.width: 1
    border.color: ArawatoStyle.dim

    ColumnLayout {
        id: notifCol
        anchors.fill: parent
        anchors.margins: 7
        spacing: 5

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                Layout.fillWidth: true
                text: "┤ " + Translation.tr("NOTIFICATIONS") + " (" + root.totalCount + ") ├"
                color: ArawatoStyle.crimson
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
                font.bold: true
            }

            MainMenuBtn {
                visible: root.totalCount > 0
                label: Translation.tr("[CLEAR ALL ×]")
                onClicked: Notifications.discardAllNotifications()
            }
        }

        Text {
            visible: root.totalCount === 0
            text: Translation.tr("  [NO NOTIFICATIONS IN HISTORY]")
            color: ArawatoStyle.mute
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textSmall
        }

        ListView {
            id: histList
            visible: root.totalCount > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(220, contentHeight)
            clip: true
            spacing: 4
            boundsBehavior: Flickable.StopAtBounds
            model: root.notifList

            delegate: Rectangle {
                id: nCard
                required property var modelData
                readonly property string bodyText: String(modelData?.body ?? "").replace(/\s+/g, " ").trim()
                readonly property string timeStr: root.fmtTime(Number(modelData?.time ?? 0))
                readonly property var notifActions: Array.isArray(modelData?.actions) ? modelData.actions.slice(0, 3) : []

                width: histList.width
                height: cardCol.implicitHeight + 10
                color: nRowMa.containsMouse ? ArawatoStyle.graphiteHover : ArawatoStyle.graphite
                border.width: 1
                border.color: nRowMa.containsMouse ? ArawatoStyle.crimsonDim : ArawatoStyle.dim

                MouseArea {
                    id: nRowMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (nCard.modelData?.notificationId !== undefined)
                            Notifications.open(nCard.modelData.notificationId)
                    }
                }

                ColumnLayout {
                    id: cardCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 5
                    spacing: 3

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 5
                        Text {
                            text: "[" + String(nCard.modelData?.appName || "SYS").toUpperCase() + "]"
                            color: ArawatoStyle.crimson
                            font.family: ArawatoStyle.fontUi
                            font.pixelSize: ArawatoStyle.textMicro
                            font.bold: true
                        }
                        Text {
                            Layout.fillWidth: true
                            text: String(nCard.modelData?.summary || nCard.bodyText || "")
                            color: ArawatoStyle.bone
                            font.family: ArawatoStyle.fontUi
                            font.pixelSize: ArawatoStyle.textSmall
                            font.bold: true
                            elide: Text.ElideRight
                        }
                        Text {
                            visible: nCard.timeStr.length > 0
                            text: nCard.timeStr
                            color: ArawatoStyle.mute
                            font.family: ArawatoStyle.fontUi
                            font.pixelSize: ArawatoStyle.textMicro
                        }
                        Text {
                            text: "×"
                            color: nCloseMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.mute
                            font.family: ArawatoStyle.fontUi
                            font.pixelSize: ArawatoStyle.textSmall
                            MouseArea {
                                id: nCloseMa
                                anchors.fill: parent
                                anchors.margins: -4
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: mouse => {
                                    mouse.accepted = true
                                    if (nCard.modelData?.notificationId !== undefined)
                                        Notifications.discardNotification(nCard.modelData.notificationId)
                                }
                            }
                        }
                    }

                    Text {
                        visible: nCard.bodyText.length > 0 && nCard.bodyText !== String(nCard.modelData?.summary ?? "")
                        Layout.fillWidth: true
                        text: nCard.bodyText
                        color: ArawatoStyle.mute
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textMicro
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }

                    RowLayout {
                        visible: nCard.notifActions.length > 0
                        Layout.fillWidth: true
                        spacing: 4
                        Repeater {
                            model: nCard.notifActions
                            delegate: MainMenuBtn {
                                required property var modelData
                                label: "[" + String(modelData?.text || modelData?.identifier || "ACT").toUpperCase() + "]"
                                onClicked: {
                                    if (nCard.modelData?.notificationId !== undefined)
                                        Notifications.attemptInvokeAction(nCard.modelData.notificationId, modelData.identifier)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
