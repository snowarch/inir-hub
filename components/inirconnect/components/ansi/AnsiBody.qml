pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import "../../state"
import ".."

// Native ANSi tiled board layout for iNiRConnect: status strip + tiled terminal panes + inline sheets.
ColumnLayout {
    id: root

    property bool open: false
    readonly property real d: ConnectStyle.density
    readonly property bool isVertical: AndroidState.effectiveVertical
    readonly property real naturalHeight: headerCol.implicitHeight + root.spacing + bodyCol.implicitHeight

    spacing: 8
    implicitHeight: root.naturalHeight

    // Compact TUI command strip (device identity + text/bracket toggles)
    ColumnLayout {
        id: headerCol
        Layout.fillWidth: true
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: AndroidState.connected ? "●" : "○"
                textFormat: Text.PlainText
                color: AndroidState.connected ? ConnectStyle.success : ConnectStyle.muted
                font.family: ConnectStyle.fontMono
                font.pixelSize: ConnectStyle.typeMeta
                renderType: Text.NativeRendering
            }

            Text {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: AndroidState.connected
                    ? AndroidState.deviceName
                    : ConnectStyle.say(Translation.tr("No device connected"))
                textFormat: Text.PlainText
                color: ConnectStyle.text
                font.family: ConnectStyle.fontMono
                font.pixelSize: ConnectStyle.typeMeta
                font.weight: Font.Bold
                renderType: Text.NativeRendering
            }

            AnsiButton {
                visible: AndroidState.devices.length > 0
                on: AndroidState.devicesOpen
                label: AndroidState.devices.length > 1
                    ? Translation.tr("%1 dev.").arg(AndroidState.devices.length)
                    : Translation.tr("Switch")
                onClicked: AndroidState.toggleSheet("devices")
            }

            AnsiButton {
                on: AndroidState.customizeOpen
                label: "cfg"
                accessibleName: Translation.tr("Customize layout")
                onClicked: AndroidState.toggleSheet("customize")
            }

            AnsiButton {
                visible: !AndroidState.windowed
                danger: true
                label: "x"
                accessibleName: Translation.tr("Close")
                onClicked: AndroidState.open = false
            }
        }

        Flow {
            Layout.fillWidth: true
            spacing: 4

            AnsiButton {
                visible: AndroidState.isHeaderButtonVisible("mirror")
                on: AndroidState.mirrorRunning
                label: Translation.tr("Mirror")
                onClicked: AndroidState.openScrcpyWindow()
            }

            AnsiButton {
                visible: AndroidState.isHeaderButtonVisible("notifications")
                on: AndroidState.notificationsOpen
                label: Translation.tr("Notifications")
                onClicked: AndroidState.toggleSheet("notifications")
            }

            AnsiButton {
                visible: AndroidState.isHeaderButtonVisible("media")
                on: AndroidState.mediaVisible
                label: Translation.tr("Media")
                onClicked: AndroidState.mediaVisible = !AndroidState.mediaVisible
            }

            AnsiButton {
                visible: AndroidState.isHeaderButtonVisible("wireless")
                on: AndroidState.wirelessOpen
                label: "adb"
                accessibleName: Translation.tr("Wireless pairing")
                onClicked: AndroidState.toggleSheet("wireless")
            }

            AnsiButton {
                visible: AndroidState.isHeaderButtonVisible("unlock")
                label: "unlock"
                accessibleName: Translation.tr("Wake and unlock")
                onClicked: AndroidState.wakeAndUnlock()
            }

            AnsiButton {
                visible: AndroidState.isHeaderButtonVisible("layout")
                on: AndroidState.verticalLayout
                label: Translation.tr("Layout")
                onClicked: AndroidState.verticalLayout = !AndroidState.verticalLayout
            }

            AnsiButton {
                visible: AndroidState.isHeaderButtonVisible("windowed")
                on: AndroidState.windowed
                label: Translation.tr("Window")
                onClicked: AndroidState.windowed = !AndroidState.windowed
            }

            AnsiButton {
                visible: !AndroidState.windowed && AndroidState.isHeaderButtonVisible("pin")
                on: AndroidState.pinned
                label: "pin"
                accessibleName: AndroidState.pinned ? Translation.tr("Stop keeping open") : Translation.tr("Keep open")
                onClicked: AndroidState.pinned = !AndroidState.pinned
            }

            AnsiButton {
                visible: AndroidState.isHeaderButtonVisible("refresh")
                label: Translation.tr("Refresh")
                onClicked: AndroidState.refresh()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: ConnectStyle.border
        }
    }

    Flickable {
        id: bodyScroll
        Layout.fillWidth: true
        Layout.fillHeight: true
        implicitHeight: bodyCol.implicitHeight
        contentWidth: width
        contentHeight: bodyCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: bodyCol
            width: bodyScroll.width
            spacing: 8

            // Incoming call alert frame
            AnsiFrame {
                visible: AndroidState.incomingCall
                Layout.fillWidth: true
                title: Translation.tr("Incoming call")
                focused: true
                lineColor: ConnectStyle.success
                titleColor: ConnectStyle.success
                padX: 10
                padY: 4

                RowLayout {
                    width: parent.width
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: AndroidState.incomingCallCaller.length > 0
                            ? AndroidState.incomingCallCaller
                            : ConnectStyle.say(Translation.tr("Incoming call"))
                        textFormat: Text.PlainText
                        color: ConnectStyle.text
                        font.family: ConnectStyle.fontMono
                        font.pixelSize: ConnectStyle.typeMeta
                        font.weight: Font.Bold
                        renderType: Text.NativeRendering
                    }

                    AnsiButton {
                        label: Translation.tr("Mute")
                        onClicked: AndroidState.muteIncomingCall()
                    }

                    AnsiButton {
                        label: Translation.tr("Decline call")
                        danger: true
                        onClicked: AndroidState.endIncomingCall()
                    }
                }
            }

            // Shared full-featured inline sheets (styled cleanly via ANSi tokens)
            DeviceSheet { Layout.fillWidth: true }
            NotificationsSheet { Layout.fillWidth: true }
            ShareSheet { Layout.fillWidth: true }
            WirelessSheet { Layout.fillWidth: true }
            CustomizeSheet { Layout.fillWidth: true }

            // Empty state when all modules hidden
            AnsiFrame {
                visible: !AndroidState.anyModuleVisible
                Layout.fillWidth: true
                title: Translation.tr("MODULES")
                padX: 10
                padY: 10

                ColumnLayout {
                    width: parent.width
                    spacing: 6

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: ConnectStyle.say(Translation.tr("All modules are hidden"))
                        textFormat: Text.PlainText
                        color: ConnectStyle.muted
                        font.family: ConnectStyle.fontMono
                        font.pixelSize: ConnectStyle.typeCaption
                        renderType: Text.NativeRendering
                    }

                    AnsiButton {
                        Layout.alignment: Qt.AlignHCenter
                        on: true
                        label: Translation.tr("Customize layout")
                        onClicked: AndroidState.toggleSheet("customize")
                    }
                }
            }

            // Tiled ANSi Board of module panes
            GridLayout {
                visible: AndroidState.anyModuleVisible
                columns: root.isVertical ? 1 : 2
                Layout.fillWidth: true
                rowSpacing: 8
                columnSpacing: 8

                AnsiMirrorPane {
                    visible: AndroidState.showMirror
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop
                    Layout.preferredWidth: root.isVertical ? -1 : Math.round(230 * root.d)
                }

                ColumnLayout {
                    visible: AndroidState.hasRightColumn
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop
                    Layout.preferredWidth: root.isVertical ? -1 : Math.round(360 * root.d)
                    spacing: 8

                    AnsiStatusPane {
                        visible: AndroidState.showStatus
                        Layout.fillWidth: true
                    }

                    AnsiMediaPane {
                        visible: AndroidState.mediaVisible
                        Layout.fillWidth: true
                    }

                    AnsiActionsPane {
                        visible: AndroidState.hasVisibleActions
                        Layout.fillWidth: true
                    }
                }
            }
        }

        // Minimal 2px terminal scrollbar indicator
        Rectangle {
            visible: bodyScroll.contentHeight > bodyScroll.height + 2
            anchors.right: parent.right
            y: bodyScroll.visibleArea.yPosition * bodyScroll.height
            width: 2
            height: Math.max(20, bodyScroll.visibleArea.heightRatio * bodyScroll.height)
            color: ConnectStyle.accent
            opacity: 0.7
        }
    }
}
