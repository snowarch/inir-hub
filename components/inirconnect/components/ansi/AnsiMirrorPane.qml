pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.services
import qs.modules.common.widgets
import "../../state"

// ANSi phone & embedded 60 FPS scrcpy mirror pane inside a terminal AnsiFrame.
AnsiFrame {
    id: root

    readonly property real d: ConnectStyle.density
    readonly property bool embeddedLive: AndroidState.mirrorEmbeddedActive
    readonly property real phoneAspect: AndroidState.phoneScreenW / Math.max(1, AndroidState.phoneScreenH)

    title: Translation.tr("Phone & mirror")
    status: root.embeddedLive ? "live 60fps" : (AndroidState.mirrorRunning ? "window" : (AndroidState.hasAdb ? "adb" : ""))
    focused: root.embeddedLive || AndroidState.mirrorRunning
    padX: 10
    padY: 6

    ColumnLayout {
        id: paneCol
        width: parent.width
        spacing: 8

        Item {
            id: stageHost
            Layout.fillWidth: true
            Layout.minimumHeight: Math.round((root.embeddedLive ? 360 : 148) * root.d)
            implicitHeight: root.embeddedLive
                ? Math.max(Math.round(370 * root.d), Math.min(Math.round(430 * root.d), Math.round((Math.max(180, width) - 4) / root.phoneAspect) + 4))
                : idleCol.implicitHeight + 16

            // Idle or external window terminal readout
            ColumnLayout {
                id: idleCol
                visible: !root.embeddedLive
                anchors.centerIn: parent
                width: parent.width
                spacing: 8

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: AndroidState.connected
                        ? "┌──────┐\n│ [OK] │\n│  ──  │\n└──────┘"
                        : "┌──────┐\n│  --  │\n│  ──  │\n└──────┘"
                    textFormat: Text.PlainText
                    color: AndroidState.connected ? ConnectStyle.accent : ConnectStyle.muted
                    font.family: ConnectStyle.fontMono
                    font.pixelSize: ConnectStyle.typeCaption
                    lineHeight: 1.05
                    renderType: Text.NativeRendering
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: AndroidState.mirrorRunning
                            ? ConnectStyle.say(Translation.tr("Mirror active in window"))
                            : (AndroidState.connected ? AndroidState.deviceName : ConnectStyle.say(Translation.tr("No device connected")))
                        textFormat: Text.PlainText
                        color: ConnectStyle.text
                        font.family: ConnectStyle.fontMono
                        font.pixelSize: ConnectStyle.typeMeta
                        font.weight: Font.Bold
                        renderType: Text.NativeRendering
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: {
                            if (AndroidState.mirrorRunning) return AndroidState.deviceName
                            if (AndroidState.hasAdb) return AndroidState.selectedSerial
                            if (AndroidState.hasKde) return AndroidState.deviceIp.length > 0 ? `kde · ${AndroidState.deviceIp}` : "kde"
                            return ConnectStyle.say(Translation.tr("Connect via USB or Wireless ADB"))
                        }
                        textFormat: Text.PlainText
                        color: ConnectStyle.muted
                        font.family: ConnectStyle.fontMono
                        font.pixelSize: ConnectStyle.typeCaption
                        renderType: Text.NativeRendering
                    }
                }

                Flow {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.maximumWidth: parent.width
                    spacing: 6

                    AnsiButton {
                        enabled: AndroidState.connected
                        on: AndroidState.connected
                        label: {
                            if (AndroidState.mirrorRunning) return Translation.tr("Stop mirror")
                            if (!AndroidState.hasAdb && AndroidState.hasKde) return Translation.tr("Pair ADB for mirror")
                            return Translation.tr("Start mirror")
                        }
                        onClicked: AndroidState.openScrcpyWindow()
                    }

                    AnsiButton {
                        visible: AndroidState.mirrorRunning
                        label: Translation.tr("Embed mirror here")
                        onClicked: AndroidState.embedMirror()
                    }

                    AnsiButton {
                        visible: !AndroidState.mirrorRunning
                        checkable: true
                        on: AndroidState.mirrorInPanel
                        label: Translation.tr("Mirror inside panel")
                        onClicked: AndroidState.mirrorInPanel = !AndroidState.mirrorInPanel
                    }

                    AnsiButton {
                        visible: !AndroidState.mirrorRunning && !AndroidState.mirrorInPanel
                        checkable: true
                        on: AndroidState.mirrorFloating
                        label: Translation.tr("Floating mirror")
                        onClicked: AndroidState.mirrorFloating = !AndroidState.mirrorFloating
                    }
                }
            }

            // Live 60 FPS GPU-captured Android screen with crisp TUI bezel and HUD
            Item {
                id: liveWrapper
                visible: root.embeddedLive
                anchors.fill: parent

                Rectangle {
                    id: liveStage
                    anchors.centerIn: parent
                    width: Math.round(Math.min(liveWrapper.width, liveWrapper.height * root.phoneAspect))
                    height: Math.round(liveStage.width / root.phoneAspect)
                    color: "#0A0B0E" // literal: dark bezel backdrop for phone display
                    border.width: 1
                    border.color: ConnectStyle.accent
                    clip: true

                    LiveWindowCapture {
                        id: liveCap
                        anchors.fill: parent
                        anchors.margins: 1
                        windowId: AndroidState.scrcpyWindowId
                        active: AndroidState.open && root.embeddedLive
                        live: true
                        fillMode: Image.PreserveAspectCrop
                        settleMs: 0
                    }

                    Text {
                        visible: !liveCap.streaming
                        anchors.centerIn: parent
                        width: parent.width - 16
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        text: ConnectStyle.say(Translation.tr("Starting live mirror..."))
                        textFormat: Text.PlainText
                        color: "#D0D4DC" // literal: muted light ink on dark phone bezel
                        font.family: ConnectStyle.fontMono
                        font.pixelSize: ConnectStyle.typeCaption
                        renderType: Text.NativeRendering
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor

                        property real downX: 0
                        property real downY: 0
                        property double downTime: 0

                        onPressed: mouse => {
                            if (mouse.button !== Qt.LeftButton) return
                            downX = mouse.x
                            downY = mouse.y
                            downTime = Date.now()
                        }

                        onReleased: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                AndroidState.sendKeyEvent("KEYCODE_BACK")
                                return
                            }
                            if (mouse.button === Qt.MiddleButton) {
                                AndroidState.sendKeyEvent("KEYCODE_HOME")
                                return
                            }
                            if (mouse.button !== Qt.LeftButton) return
                            const dist = Math.hypot(mouse.x - downX, mouse.y - downY)
                            const nx1 = Math.max(0, Math.min(1, downX / Math.max(1, width)))
                            const ny1 = Math.max(0, Math.min(1, downY / Math.max(1, height)))
                            if (dist < 12) {
                                AndroidState.sendTap(nx1, ny1)
                            } else {
                                const nx2 = Math.max(0, Math.min(1, mouse.x / Math.max(1, width)))
                                const ny2 = Math.max(0, Math.min(1, mouse.y / Math.max(1, height)))
                                const dt = Math.max(100, Math.min(900, Date.now() - downTime))
                                AndroidState.sendSwipe(nx1, ny1, nx2, ny2, dt)
                            }
                        }

                        onWheel: wheel => {
                            const nx = Math.max(0, Math.min(1, wheel.x / Math.max(1, width)))
                            const ny = Math.max(0, Math.min(1, wheel.y / Math.max(1, height)))
                            AndroidState.sendScroll(nx, ny, wheel.angleDelta.y)
                        }
                    }

                    // Compact terminal HUD bar on top-right of live mirror
                    Rectangle {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 4
                        width: hudRow.implicitWidth + 6
                        height: hudRow.implicitHeight + 2
                        color: "#CC0A0B0E" // literal: dark translucent TUI HUD over live video
                        border.width: 1
                        border.color: ConnectStyle.border

                        Row {
                            id: hudRow
                            anchors.centerIn: parent
                            spacing: 2

                            AnsiButton {
                                plain: true
                                raw: true
                                label: "kb"
                                on: AndroidState.mirrorKeyboardOpen
                                onClicked: {
                                    AndroidState.mirrorKeyboardOpen = !AndroidState.mirrorKeyboardOpen
                                    if (AndroidState.mirrorKeyboardOpen) remoteKbInput.forceActiveFocus()
                                }
                            }

                            AnsiButton {
                                plain: true
                                raw: true
                                label: "pop"
                                onClicked: AndroidState.popOutMirror()
                            }

                            AnsiButton {
                                plain: true
                                raw: true
                                label: "x"
                                danger: true
                                onClicked: AndroidState.stopMirror()
                            }
                        }
                    }
                }
            }
        }

        // Terminal prompt input for remote keyboard
        RowLayout {
            visible: root.embeddedLive && AndroidState.mirrorKeyboardOpen
            Layout.fillWidth: true
            spacing: 4

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: Math.max(24, Math.round(ConnectStyle.typeCaption * 1.9))
                color: "transparent"
                border.width: 1
                border.color: remoteKbInput.activeFocus ? ConnectStyle.accent : ConnectStyle.border

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 6
                    anchors.rightMargin: 6
                    spacing: 4

                    Text {
                        text: ">"
                        textFormat: Text.PlainText
                        color: ConnectStyle.accent
                        font.family: ConnectStyle.fontMono
                        font.pixelSize: ConnectStyle.typeCaption
                        font.weight: Font.Bold
                        renderType: Text.NativeRendering
                    }

                    TextInput {
                        id: remoteKbInput
                        Layout.fillWidth: true
                        color: ConnectStyle.text
                        font.family: ConnectStyle.fontMono
                        font.pixelSize: ConnectStyle.typeCaption
                        clip: true
                        onAccepted: {
                            AndroidState.sendRemoteText(remoteKbInput.text, true)
                            remoteKbInput.text = ""
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: remoteKbInput.text.length === 0 && !remoteKbInput.activeFocus
                            text: ConnectStyle.say(Translation.tr("Type on phone..."))
                            textFormat: Text.PlainText
                            color: ConnectStyle.muted
                            font.family: ConnectStyle.fontMono
                            font.pixelSize: ConnectStyle.typeCaption
                            renderType: Text.NativeRendering
                        }
                    }
                }
            }

            AnsiButton {
                label: "bs"
                accessibleName: Translation.tr("Backspace")
                onClicked: AndroidState.sendRemoteBackspace()
            }

            AnsiButton {
                label: Translation.tr("Send")
                on: true
                onClicked: {
                    AndroidState.sendRemoteText(remoteKbInput.text, false)
                    remoteKbInput.text = ""
                }
            }
        }

        // Android navigation buttons in terminal style
        RowLayout {
            visible: AndroidState.showNavButtons
            Layout.fillWidth: true
            spacing: 4

            AnsiButton {
                Layout.fillWidth: true
                label: Translation.tr("Back")
                hot: "<"
                onClicked: AndroidState.sendKeyEvent("KEYCODE_BACK")
            }

            AnsiButton {
                Layout.fillWidth: true
                label: Translation.tr("Home")
                hot: "o"
                onClicked: AndroidState.sendKeyEvent("KEYCODE_HOME")
            }

            AnsiButton {
                Layout.fillWidth: true
                label: Translation.tr("Recents")
                hot: "="
                onClicked: AndroidState.sendKeyEvent("KEYCODE_APP_SWITCH")
            }
        }
    }
}
