pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.services
import qs.modules.silknir.core

// Lightweight inline System Tray segment backed by Quickshell.Services.SystemTray + TrayService.
SilkActionPill {
    id: root

    clickable: false
    minWidth: 44
    visible: root.trayItems.length > 0

    readonly property var trayItems: {
        const list = SystemTray.items?.values ?? []
        if (!TrayService.smartTray) return list
        return list.filter(item => item && item.status !== Status.Passive)
    }

    Repeater {
        model: root.trayItems
        delegate: Item {
            id: traySlot
            required property SystemTrayItem modelData

            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: 20
            implicitHeight: 20

            Image {
                anchors.centerIn: parent
                width: 16
                height: 16
                source: String(traySlot.modelData?.icon ?? "")
                sourceSize.width: 32
                sourceSize.height: 32
                asynchronous: true
                smooth: true
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    const item = traySlot.modelData
                    if (!item) return
                    if (mouse.button === Qt.RightButton) {
                        if (item.hasMenu && traySlot.QsWindow?.window) {
                            const pt = traySlot.mapToItem(null, mouse.x, mouse.y)
                            item.display(traySlot.QsWindow.window, pt.x, pt.y)
                        } else {
                            item.secondaryActivate()
                        }
                        return
                    }
                    if (mouse.button === Qt.MiddleButton) {
                        item.secondaryActivate()
                        return
                    }
                    if (!TrayService.smartToggle(item))
                        item.activate()
                }
            }
        }
    }
}
