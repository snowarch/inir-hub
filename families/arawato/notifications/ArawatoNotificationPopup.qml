pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import qs
import qs.services
import qs.modules.common
import qs.modules.arawato.style

Scope {
    id: root

    readonly property var targetScreens: {
        const screens = Quickshell.screens
        const list = Config.options?.notifications?.screenList ?? []
        if (!list || list.length === 0)
            return screens
        const matched = screens.filter(s => list.includes(s?.name ?? ""))
        return matched.length > 0 ? matched : screens
    }

    function resolveArtSource(notif): string {
        const img = String(notif?.image ?? "").trim()
        if (img.length > 0) {
            if (img.startsWith("/") && !img.startsWith("//"))
                return "file://" + img
            return img
        }
        const icon = String(notif?.appIcon ?? "").trim()
        if (icon.length === 0)
            return ""
        if (icon.startsWith("image://") || icon.startsWith("file://"))
            return icon
        if (icon.startsWith("/"))
            return "file://" + icon
        return Quickshell.iconPath(icon, true)
    }

    Component.onCompleted: Notifications.ensureInitialized()

    Loader {
        id: popupLoader
        property bool resident: (Notifications.popupList?.length ?? 0) > 0
        active: resident

        Connections {
            target: Notifications
            function onPopupListChanged(): void {
                if ((Notifications.popupList?.length ?? 0) > 0) {
                    graceTimer.stop()
                    popupLoader.resident = true
                } else {
                    graceTimer.restart()
                }
            }
        }

        Timer {
            id: graceTimer
            interval: 350
            onTriggered: popupLoader.resident = (Notifications.popupList?.length ?? 0) > 0
        }

        sourceComponent: Variants {
            model: root.targetScreens

            PanelWindow {
                id: win
                required property ShellScreen modelData

                readonly property var items: Notifications.popupList ?? []
                readonly property bool hasItems: items.length > 0 && !GlobalStates.screenLocked && !Notifications.popupInhibited
                property real reveal: 0.0
                NumberAnimation {
                    id: openAnim
                    target: win
                    property: "reveal"
                    from: 0.0
                    to: 1.0
                    duration: ArawatoStyle.panelTransitionDuration
                    easing.type: Easing.OutCubic
                }
                function _syncReveal(): void {
                    openAnim.stop()
                    if (!win.hasItems) {
                        win.reveal = 0.0
                        return
                    }
                    if (ArawatoStyle.panelTransitionsEnabled) {
                        win.reveal = 0.0
                        openAnim.start()
                    } else {
                        win.reveal = 1.0
                    }
                }
                onHasItemsChanged: win._syncReveal()
                Component.onCompleted: win._syncReveal()

                screen: modelData
                visible: hasItems
                color: "transparent"
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.namespace: "quickshell:arawato-notifications"
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

                anchors {
                    top: true
                    left: true
                }

                margins {
                    top: ArawatoStyle.barHeight + ArawatoStyle.barMargin * 2 + 8
                    left: ArawatoStyle.barMargin + 6
                }

                implicitWidth: Math.min(380, (screen?.width ?? 1366) - 24)
                implicitHeight: Math.min(listCol.implicitHeight + 12, (screen?.height ?? 768) * 0.75)

                Item { id: emptyMask; width: 0; height: 0 }
                mask: Region {
                    item: win.hasItems ? listCol : emptyMask
                }

                ColumnLayout {
                    id: listCol
                    anchors.top: parent.top
                    anchors.topMargin: 8
                    anchors.left: parent.left
                    anchors.right: parent.right
                    spacing: 12
                    opacity: win.reveal
                    transform: Translate { x: (1.0 - win.reveal) * -7 }

                    Repeater {
                        model: win.items

                        delegate: Rectangle {
                            id: card
                            required property var modelData

                            property real reveal: 1.0
                            NumberAnimation {
                                id: cardOpenAnim
                                target: card
                                property: "reveal"
                                from: 0.0
                                to: 1.0
                                duration: ArawatoStyle.panelTransitionDuration
                                easing.type: Easing.OutCubic
                            }
                            Component.onCompleted: {
                                if (ArawatoStyle.panelTransitionsEnabled) {
                                    card.reveal = 0.0
                                    cardOpenAnim.start()
                                } else {
                                    card.reveal = 1.0
                                }
                            }

                            readonly property bool isCritical: modelData?.urgency === NotificationUrgency.Critical
                            readonly property string appLabel: String(modelData?.appName || "SYSTEM").toUpperCase()
                            readonly property string summaryText: String(modelData?.summary ?? "")
                            readonly property string bodyText: String(modelData?.body ?? "")
                            readonly property string artSource: root.resolveArtSource(modelData)
                            readonly property var actionList: Array.from(modelData?.actions ?? [])

                            Layout.fillWidth: true
                            implicitHeight: Math.max(cardRow.implicitHeight + 24, artFrame.visible ? 74 : 0)
                            color: cardMa.containsMouse ? ArawatoStyle.graphiteHover : ArawatoStyle.panelSurface
                            border.width: ArawatoStyle.borderWidth
                            border.color: isCritical ? ArawatoStyle.crimson : (cardMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.dim)
                            opacity: card.reveal
                            transform: Translate {
                                x: (1.0 - card.reveal) * -7
                            }

                            Rectangle {
                                visible: ArawatoStyle.glowEnabled
                                anchors.fill: parent
                                anchors.margins: -2
                                color: "transparent"
                                border.width: 3
                                border.color: card.isCritical ? ArawatoStyle.neonGlowStrong : ArawatoStyle.neonGlow
                            }

                            Rectangle {
                                visible: ArawatoStyle.doubleBorder
                                anchors.fill: parent
                                anchors.margins: ArawatoStyle.borderWidth + 1
                                color: "transparent"
                                border.width: 1
                                border.color: isCritical ? ArawatoStyle.crimson : ArawatoStyle.dim
                            }

                            MouseArea {
                                id: cardMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (card.modelData?.notificationId !== undefined)
                                        Notifications.open(card.modelData.notificationId)
                                }
                            }

                            Rectangle {
                                anchors.top: parent.top
                                anchors.topMargin: -9
                                anchors.left: parent.left
                                anchors.leftMargin: 10
                                width: headerText.implicitWidth + 10
                                height: 18
                                color: ArawatoStyle.carbon

                                Text {
                                    id: headerText
                                    anchors.centerIn: parent
                                    text: "┤ " + card.appLabel + " ├"
                                    color: card.isCritical ? ArawatoStyle.crimson : ArawatoStyle.bone
                                    font.family: ArawatoStyle.fontUi
                                    font.pixelSize: ArawatoStyle.textSmall
                                }
                            }

                            Rectangle {
                                anchors.top: parent.top
                                anchors.topMargin: -9
                                anchors.right: parent.right
                                anchors.rightMargin: 10
                                width: closeText.implicitWidth + 8
                                height: 18
                                color: closeMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.carbon

                                Text {
                                    id: closeText
                                    anchors.centerIn: parent
                                    text: "[×]"
                                    color: ArawatoStyle.bone
                                    font.family: ArawatoStyle.fontUi
                                    font.pixelSize: ArawatoStyle.textSmall
                                }

                                MouseArea {
                                    id: closeMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: mouse => {
                                        mouse.accepted = true
                                        if (card.modelData?.notificationId !== undefined)
                                            Notifications.discardNotification(card.modelData.notificationId)
                                    }
                                }
                            }

                            RowLayout {
                                id: cardRow
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 12
                                anchors.topMargin: 15
                                spacing: 10

                                Rectangle {
                                    id: artFrame
                                    visible: card.artSource.length > 0 && artImg.status !== Image.Error
                                    Layout.alignment: Qt.AlignTop
                                    implicitWidth: 46
                                    implicitHeight: 46
                                    color: ArawatoStyle.carbon
                                    border.width: 1
                                    border.color: card.isCritical ? ArawatoStyle.crimson : ArawatoStyle.dim

                                    Image {
                                        id: artImg
                                        anchors.fill: parent
                                        anchors.margins: 2
                                        source: card.artSource
                                        fillMode: Image.PreserveAspectCrop
                                        sourceSize.width: 92
                                        sourceSize.height: 92
                                        asynchronous: true
                                        cache: true
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 4

                                    Text {
                                        visible: card.summaryText.length > 0
                                        Layout.fillWidth: true
                                        text: card.summaryText
                                        color: ArawatoStyle.bone
                                        font.family: ArawatoStyle.fontUi
                                        font.pixelSize: ArawatoStyle.textUi
                                        font.bold: true
                                        wrapMode: Text.WordWrap
                                        maximumLineCount: 2
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        visible: card.bodyText.length > 0
                                        Layout.fillWidth: true
                                        text: card.bodyText
                                        color: ArawatoStyle.mute
                                        font.family: ArawatoStyle.fontUi
                                        font.pixelSize: ArawatoStyle.textSmall
                                        wrapMode: Text.WordWrap
                                        maximumLineCount: 4
                                        elide: Text.ElideRight
                                    }

                                    RowLayout {
                                        visible: card.actionList.length > 0
                                        Layout.fillWidth: true
                                        Layout.topMargin: 4
                                        spacing: 6

                                        Repeater {
                                            model: card.actionList
                                            delegate: Rectangle {
                                                required property var modelData
                                                implicitWidth: actLabel.implicitWidth + 12
                                                height: 22
                                                color: actMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.carbon
                                                border.width: 1
                                                border.color: ArawatoStyle.crimson

                                                Text {
                                                    id: actLabel
                                                    anchors.centerIn: parent
                                                    text: "[" + String(modelData?.text ?? "OK").toUpperCase() + "]"
                                                    color: ArawatoStyle.bone
                                                    font.family: ArawatoStyle.fontUi
                                                    font.pixelSize: ArawatoStyle.textSmall
                                                }

                                                MouseArea {
                                                    id: actMa
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: mouse => {
                                                        mouse.accepted = true
                                                        if (card.modelData?.notificationId !== undefined && modelData?.identifier)
                                                            Notifications.attemptInvokeAction(card.modelData.notificationId, modelData.identifier)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
