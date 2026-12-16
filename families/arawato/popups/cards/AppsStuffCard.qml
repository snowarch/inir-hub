pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import qs
import qs.services
import qs.modules.common
import qs.modules.arawato.style
import qs.modules.arawato.state

Item {
    id: root

    readonly property var trayItems: Array.from(SystemTray.items?.values ?? []).filter(i => TrayService.isValidItem(i))
    readonly property var activeTray: {
        if (ArawatoState.selectedTrayItem && root.trayItems.includes(ArawatoState.selectedTrayItem))
            return ArawatoState.selectedTrayItem
        return root.trayItems.length > 0 ? root.trayItems[0] : null
    }
    readonly property var windowList: ArawatoState.windows
    property int expandedMenuIdx: -1

    onActiveTrayChanged: expandedMenuIdx = -1

    QsMenuOpener {
        id: trayMenuOpener
        menu: root.activeTray?.menu ?? null
    }

    implicitWidth: 312
    implicitHeight: Math.min(440, mainCol.implicitHeight)

    Flickable {
        anchors.fill: parent
        contentWidth: width
        contentHeight: mainCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: mainCol
            width: parent.width
            spacing: 10

            // 1. SELECTOR Y MENÚ DE APLICACIÓN EN BANDEJA (TRAY)
            Rectangle {
                visible: root.trayItems.length > 0
                Layout.fillWidth: true
                implicitHeight: trayBox.implicitHeight + 14
                color: ArawatoStyle.carbon
                border.width: 1
                border.color: ArawatoStyle.dim

                ColumnLayout {
                    id: trayBox
                    anchors.fill: parent
                    anchors.margins: 7
                    spacing: 6

                    // Fila de pestañas con los iconos del tray
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Repeater {
                            model: root.trayItems
                            delegate: Rectangle {
                                id: tabBtn
                                required property var modelData
                                readonly property bool isCurrent: root.activeTray === modelData
                                readonly property string iconSrc: {
                                    const safe = TrayService.getSafeIcon(modelData)
                                    if (safe && safe.length > 0) return safe
                                    return AppSearch.getIconSource(String(modelData?.id || modelData?.title || ""), "application-x-executable")
                                }

                                width: 24
                                height: 24
                                color: isCurrent ? ArawatoStyle.graphiteActive : ArawatoStyle.graphite
                                border.width: 1
                                border.color: isCurrent ? ArawatoStyle.crimson : ArawatoStyle.dim

                                Image {
                                    anchors.centerIn: parent
                                    width: 15
                                    height: 15
                                    source: tabBtn.iconSrc
                                    sourceSize.width: 30
                                    sourceSize.height: 30
                                    asynchronous: true
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ArawatoState.selectedTrayItem = tabBtn.modelData
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            Layout.leftMargin: 4
                            text: String(root.activeTray?.title || root.activeTray?.tooltipTitle || root.activeTray?.id || "").toUpperCase()
                            color: ArawatoStyle.crimson
                            font.family: ArawatoStyle.fontUi
                            font.pixelSize: ArawatoStyle.textSmall
                            font.bold: true
                            elide: Text.ElideRight
                        }
                    }

                    // Acción rápida de activar/enfocar la app de bandeja
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 24
                        color: openTrayMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.graphite
                        border.width: 1
                        border.color: ArawatoStyle.crimsonDim

                        Text {
                            anchors.centerIn: parent
                            text: Translation.tr("[>] OPEN / FOCUS WINDOW")
                            color: ArawatoStyle.bone
                            font.family: ArawatoStyle.fontUi
                            font.pixelSize: ArawatoStyle.textSmall
                        }

                        MouseArea {
                            id: openTrayMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const item = root.activeTray
                                if (!item) return
                                if (!TrayService.smartToggle(item))
                                    item.activate()
                                ArawatoState.closePopups()
                            }
                        }
                    }

                    // Menú nativo DBus de la aplicación (QsMenuOpener)
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        visible: (trayMenuOpener.children?.values?.length ?? 0) > 0

                        Repeater {
                            model: trayMenuOpener.children ? trayMenuOpener.children.values : []
                            delegate: ColumnLayout {
                                id: menuEntry
                                required property var modelData
                                required property int index
                                readonly property bool isSep: modelData?.isSeparator ?? false
                                readonly property bool enabledItem: modelData?.enabled ?? false
                                readonly property bool hasSub: modelData?.hasChildren ?? false
                                readonly property bool expanded: root.expandedMenuIdx === index

                                Layout.fillWidth: true
                                spacing: 2

                                Rectangle {
                                    visible: menuEntry.isSep
                                    Layout.fillWidth: true
                                    height: 1
                                    color: ArawatoStyle.dim
                                }

                                Rectangle {
                                    visible: !menuEntry.isSep
                                    Layout.fillWidth: true
                                    implicitHeight: 24
                                    color: mMa.containsMouse && menuEntry.enabledItem ? ArawatoStyle.graphiteHover : "transparent"

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 6
                                        anchors.rightMargin: 6
                                        spacing: 6

                                        Text {
                                            visible: (menuEntry.modelData?.buttonType ?? QsMenuButtonType.None) !== QsMenuButtonType.None
                                            text: (menuEntry.modelData?.checkState ?? Qt.Unchecked) === Qt.Checked ? "[x]" : "[ ]"
                                            color: ArawatoStyle.crimson
                                            font.family: ArawatoStyle.fontUi
                                            font.pixelSize: ArawatoStyle.textSmall
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: String(menuEntry.modelData?.text ?? "").replace(/&/g, "")
                                            color: menuEntry.enabledItem ? ArawatoStyle.bone : ArawatoStyle.mute
                                            font.family: ArawatoStyle.fontUi
                                            font.pixelSize: ArawatoStyle.textSmall
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            visible: menuEntry.hasSub
                                            text: menuEntry.expanded ? "▾" : "▸"
                                            color: ArawatoStyle.crimson
                                            font.family: ArawatoStyle.fontUi
                                            font.pixelSize: ArawatoStyle.textSmall
                                        }
                                    }

                                    MouseArea {
                                        id: mMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        enabled: menuEntry.enabledItem
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (menuEntry.hasSub) {
                                                root.expandedMenuIdx = menuEntry.expanded ? -1 : menuEntry.index
                                            } else {
                                                menuEntry.modelData?.triggered()
                                                ArawatoState.closePopups()
                                            }
                                        }
                                    }
                                }

                                QsMenuOpener {
                                    id: subOpener
                                    menu: menuEntry.expanded ? menuEntry.modelData : null
                                }

                                Repeater {
                                    model: subOpener.children ? subOpener.children.values : []
                                    delegate: Rectangle {
                                        id: subRow
                                        required property var modelData
                                        readonly property bool subEnabled: modelData?.enabled ?? false
                                        visible: !(modelData?.isSeparator ?? false)
                                        Layout.fillWidth: true
                                        Layout.leftMargin: 12
                                        implicitHeight: 22
                                        color: subMa.containsMouse && subEnabled ? ArawatoStyle.graphiteHover : "transparent"

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.margins: 6
                                            text: "· " + String(subRow.modelData?.text ?? "").replace(/&/g, "")
                                            color: subRow.subEnabled ? ArawatoStyle.bone : ArawatoStyle.mute
                                            font.family: ArawatoStyle.fontUi
                                            font.pixelSize: ArawatoStyle.textSmall
                                            elide: Text.ElideRight
                                        }

                                        MouseArea {
                                            id: subMa
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            enabled: subRow.subEnabled
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                subRow.modelData?.triggered()
                                                ArawatoState.closePopups()
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // 2. VENTANAS ABIERTAS
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: winCol.implicitHeight + 14
                color: ArawatoStyle.carbon
                border.width: 1
                border.color: ArawatoStyle.dim

                ColumnLayout {
                    id: winCol
                    anchors.fill: parent
                    anchors.margins: 7
                    spacing: 5

                    Text {
                        Layout.fillWidth: true
                        text: "WIN :: " + Translation.tr("WINDOWS") + " (" + root.windowList.length + ")"
                        color: ArawatoStyle.crimson
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textSmall
                        font.bold: true
                    }

                    Text {
                        visible: root.windowList.length === 0
                        text: Translation.tr("  [NO ACTIVE WINDOWS]")
                        color: ArawatoStyle.mute
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textSmall
                    }

                    Repeater {
                        model: root.windowList
                        delegate: Rectangle {
                            id: winRow
                            required property var modelData
                            readonly property bool focused: modelData?.focused ?? false
                            readonly property string iconSrc: AppSearch.getIconSource(
                                String(modelData?.appId || "application-x-executable"), "application-x-executable"
                            )

                            Layout.fillWidth: true
                            implicitHeight: 24
                            color: winMa.containsMouse
                                ? ArawatoStyle.graphiteHover
                                : (focused ? ArawatoStyle.graphiteActive : ArawatoStyle.graphite)
                            border.width: 1
                            border.color: (focused || winMa.containsMouse) ? ArawatoStyle.crimson : ArawatoStyle.dim

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 6
                                anchors.rightMargin: 6
                                spacing: 6

                                Image {
                                    visible: winRow.iconSrc.length > 0 && status !== Image.Error
                                    Layout.preferredWidth: 14
                                    Layout.preferredHeight: 14
                                    source: winRow.iconSrc
                                    sourceSize.width: 28
                                    sourceSize.height: 28
                                    asynchronous: true
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: String(winRow.modelData?.title || winRow.modelData?.appId || "APP")
                                    color: ArawatoStyle.bone
                                    font.family: ArawatoStyle.fontUi
                                    font.pixelSize: ArawatoStyle.textSmall
                                    elide: Text.ElideRight
                                }

                                Rectangle {
                                    width: 18
                                    height: 18
                                    color: closeWinMa.containsMouse ? ArawatoStyle.crimson : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: "×"
                                        color: ArawatoStyle.bone
                                        font.family: ArawatoStyle.fontUi
                                        font.pixelSize: ArawatoStyle.textSmall
                                    }

                                    MouseArea {
                                        id: closeWinMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: mouse => {
                                            mouse.accepted = true
                                            if (winRow.modelData?.id !== undefined)
                                                ArawatoState.closeWindow(winRow.modelData)
                                        }
                                    }
                                }
                            }

                            MouseArea {
                                id: winMa
                                anchors.fill: parent
                                anchors.rightMargin: 24
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (winRow.modelData?.id !== undefined) {
                                        ArawatoState.focusWindow(winRow.modelData)
                                        ArawatoState.closePopups()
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
