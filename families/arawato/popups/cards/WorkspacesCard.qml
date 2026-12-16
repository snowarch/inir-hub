pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import QtQuick.Layouts
import Quickshell
import qs.modules.arawato.style
import qs.modules.arawato.state

ColumnLayout {
    id: root
    property string outputName: ""
    spacing: 6

    readonly property var workspaces: ArawatoState.workspacesFor(root.outputName)
    readonly property var allWindows: ArawatoState.windows

    function windowsInWorkspace(ws: var): var {
        if (!ws) return []
        const wsId = ws.id
        if (wsId === undefined || wsId === null) return []
        return root.allWindows.filter(w => w && w.workspaceId === wsId)
    }

    function iconSourceFor(appId: string): string {
        const clean = String(appId ?? "").trim()
        if (clean.length === 0) return ""
        const entry = DesktopEntries.heuristicLookup(clean)
        const iconName = entry?.icon ?? clean
        return Quickshell.iconPath(iconName, "application-x-executable")
    }

    Text {
        visible: root.workspaces.length === 0
        text: Translation.tr("No active workspaces")
        color: ArawatoStyle.mute
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textUi
    }

    Repeater {
        model: root.workspaces

        delegate: Rectangle {
            id: wsRow
            required property var modelData
            readonly property bool focused: Boolean(modelData?.focused)
            readonly property int wsNum: Number(modelData?.idx ?? 1)
            readonly property var wsWindows: root.windowsInWorkspace(modelData)

            Layout.fillWidth: true
            implicitHeight: 34
            color: rowMa.containsMouse
                ? ArawatoStyle.graphiteHover
                : (focused ? ArawatoStyle.graphiteActive : ArawatoStyle.carbon)
            border.width: 1
            border.color: focused ? ArawatoStyle.crimson : ArawatoStyle.dim

            MouseArea {
                id: rowMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    ArawatoState.switchWorkspace(wsRow.modelData)
                    ArawatoState.closePopups()
                }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                spacing: 8

                Rectangle {
                    implicitWidth: numTxt.implicitWidth + 8
                    implicitHeight: 20
                    color: wsRow.focused ? ArawatoStyle.crimson : ArawatoStyle.graphite
                    border.width: 1
                    border.color: wsRow.focused ? ArawatoStyle.crimson : ArawatoStyle.dim

                    Text {
                        id: numTxt
                        anchors.centerIn: parent
                        text: String(wsRow.wsNum).padStart(2, "0")
                        color: wsRow.focused ? ArawatoStyle.carbon : ArawatoStyle.bone
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textSmall
                        font.bold: true
                    }
                }

                Row {
                    Layout.fillWidth: true
                    spacing: 5
                    clip: true

                    Text {
                        visible: wsRow.wsWindows.length === 0
                        text: Translation.tr("[EMPTY]")
                        color: ArawatoStyle.mute
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1)
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Repeater {
                        model: wsRow.wsWindows

                        delegate: Rectangle {
                            id: appBadge
                            required property var modelData
                            readonly property string appId: String(modelData?.appId ?? "")
                            readonly property string iconUrl: root.iconSourceFor(appId)
                            readonly property bool winFocused: Boolean(modelData?.focused)

                            width: 24
                            height: 24
                            color: appMa.containsMouse ? ArawatoStyle.graphiteHover : ArawatoStyle.graphite
                            border.width: 1
                            border.color: (winFocused || appMa.containsMouse) ? ArawatoStyle.crimson : ArawatoStyle.dim

                            Image {
                                id: appIcon
                                anchors.centerIn: parent
                                width: 16
                                height: 16
                                source: appBadge.iconUrl
                                sourceSize.width: 16
                                sourceSize.height: 16
                                asynchronous: true
                                visible: appBadge.iconUrl.length > 0 && status === Image.Ready
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: !appIcon.visible
                                text: (appBadge.appId.slice(0, 2) || "[]").toUpperCase()
                                color: ArawatoStyle.bone
                                font.family: ArawatoStyle.fontUi
                                font.pixelSize: ArawatoStyle.textSmall
                                font.bold: true
                            }

                            MouseArea {
                                id: appMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: mouse => {
                                    mouse.accepted = true
                                    ArawatoState.focusWindow(appBadge.modelData)
                                    ArawatoState.closePopups()
                                }
                            }
                        }
                    }
                }

                Text {
                    text: wsRow.focused ? Translation.tr("▸ ACTIVE") : (wsRow.wsWindows.length > 0 ? "[" + wsRow.wsWindows.length + "]" : "")
                    color: wsRow.focused ? ArawatoStyle.crimson : ArawatoStyle.mute
                    font.family: ArawatoStyle.fontUi
                    font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1)
                    font.bold: wsRow.focused
                }
            }
        }
    }
}
