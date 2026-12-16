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

RowLayout {
    id: root
    property string outputName: ""
    spacing: 5

    readonly property string distroIconSrc: AppSearch.iconSource(
        [SystemInfo.logo, SystemInfo.distroIcon, "cachyos-symbolic", "cachyos", "distributor-logo", "linux-symbolic"],
        "linux-symbolic"
    )

    readonly property var trayItems: {
        const raw = SystemTray.items?.values ?? []
        return Array.from(raw).filter(i => TrayService.isValidItem(i))
    }

    readonly property string recElapsed: {
        const t = Math.max(0, RecorderStatus.elapsedSeconds)
        const m = Math.floor(t / 60)
        const s = t % 60
        return String(m).padStart(2, "0") + ":" + String(s).padStart(2, "0")
    }

    // 1. Botón Logo Distro (CachyOS) -> Abre/cierra Overview
    Rectangle {
        Layout.preferredWidth: 20
        Layout.preferredHeight: 20
        color: GlobalStates.overviewOpen || distroMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.graphite
        border.width: 1
        border.color: GlobalStates.overviewOpen || distroMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.dim

        Image {
            id: distroImg
            anchors.centerIn: parent
            width: 13
            height: 13
            source: root.distroIconSrc
            sourceSize.width: 26
            sourceSize.height: 26
            asynchronous: true
            visible: root.distroIconSrc.length > 0 && status !== Image.Error
        }

        Text {
            visible: !distroImg.visible
            anchors.centerIn: parent
            text: "⌘"
            color: ArawatoStyle.bone
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textSmall
        }

        MouseArea {
            id: distroMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                mouse.accepted = true
                ArawatoState.closePopups()
                GlobalStates.overviewOpen = !GlobalStates.overviewOpen
            }
        }
    }

    // 2. Botón Screenrecorder
    Rectangle {
        Layout.preferredWidth: RecorderStatus.isRecording ? recText.implicitWidth + 10 : 20
        Layout.preferredHeight: 20
        color: RecorderStatus.isRecording
            ? ArawatoStyle.crimson
            : (recMa.containsMouse ? ArawatoStyle.graphiteHover : ArawatoStyle.graphite)
        border.width: 1
        border.color: (RecorderStatus.isRecording || recMa.containsMouse) ? ArawatoStyle.crimson : ArawatoStyle.dim

        Text {
            id: recText
            anchors.centerIn: parent
            text: RecorderStatus.isRecording ? ("●" + root.recElapsed) : "●"
            color: RecorderStatus.isRecording ? ArawatoStyle.bone : (recMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.bone)
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textSmall
        }

        MouseArea {
            id: recMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                mouse.accepted = true
                ArawatoState.closePopups()
                if (RecorderStatus.isRecording) {
                    Quickshell.execDetached(["bash", Directories.recordScriptPath, "--stop"])
                } else {
                    const args = ["bash", Directories.recordScriptPath]
                    if (RecorderStatus.configuredAudioMode !== "none")
                        args.push("--sound")
                    Quickshell.execDetached(args)
                }
                RecorderStatus.scheduleQuickCheck()
            }
        }
    }

    // 3. Botón Screenshot
    Rectangle {
        Layout.preferredWidth: 20
        Layout.preferredHeight: 20
        color: shotMa.containsMouse ? ArawatoStyle.graphiteHover : ArawatoStyle.graphite
        border.width: 1
        border.color: shotMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.dim

        Text {
            anchors.centerIn: parent
            text: "⌗"
            color: shotMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.bone
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textSmall
        }

        MouseArea {
            id: shotMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                mouse.accepted = true
                ArawatoState.closePopups()
                GlobalStates.openRegionScreenshot()
            }
        }
    }

    // Separador si hay apps en tray
    Rectangle {
        visible: root.trayItems.length > 0
        Layout.preferredWidth: 1
        Layout.preferredHeight: 12
        color: ArawatoStyle.dim
    }

    // 4. Iconos de aplicaciones en segundo plano (Tray) visibles en la barra
    Repeater {
        model: root.trayItems
        delegate: Rectangle {
            id: trayBtn
            required property var modelData
            readonly property bool selected: ArawatoState.topPopupId === "appsStuff" && ArawatoState.selectedTrayItem === modelData
            readonly property string iconSrc: {
                const safe = TrayService.getSafeIcon(modelData)
                if (safe && safe.length > 0) return safe
                return AppSearch.getIconSource(String(modelData?.id || modelData?.title || ""), "application-x-executable")
            }

            Layout.preferredWidth: 20
            Layout.preferredHeight: 20
            color: selected
                ? ArawatoStyle.graphiteActive
                : (tMa.containsMouse ? ArawatoStyle.graphiteHover : "transparent")
            border.width: 1
            border.color: (selected || tMa.containsMouse) ? ArawatoStyle.crimson : "transparent"

            Image {
                id: tImg
                anchors.centerIn: parent
                width: 14
                height: 14
                source: trayBtn.iconSrc
                sourceSize.width: 28
                sourceSize.height: 28
                asynchronous: true
                visible: trayBtn.iconSrc.length > 0 && status !== Image.Error
            }

            Text {
                visible: !tImg.visible
                anchors.centerIn: parent
                text: String(trayBtn.modelData?.title || trayBtn.modelData?.id || "?").slice(0, 1).toUpperCase()
                color: ArawatoStyle.bone
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
            }

            MouseArea {
                id: tMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    mouse.accepted = true
                    if (trayBtn.selected) {
                        ArawatoState.selectedTrayItem = null
                        ArawatoState.closePopups()
                    } else {
                        ArawatoState.selectedTrayItem = trayBtn.modelData
                        if (ArawatoState.topPopupId !== "appsStuff")
                            ArawatoState.togglePopup("top", "appsStuff", root.outputName)
                    }
                }
            }
        }
    }
}
