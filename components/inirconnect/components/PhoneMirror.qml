pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.services
import qs.modules.common.widgets
import "../state"

ColumnLayout {
    id: root
    readonly property real d: ConnectStyle.density
    readonly property bool embeddedLive: AndroidState.mirrorEmbeddedActive
    readonly property real phoneAspect: AndroidState.phoneScreenW / Math.max(1, AndroidState.phoneScreenH)
    spacing: Math.round(8 * root.d)
    implicitHeight: mirrorPlate.implicitHeight
        + (remoteKbRow.visible ? remoteKbRow.implicitHeight + spacing : 0)
        + (AndroidState.showNavButtons ? navRow.implicitHeight + spacing : 0)

    ConnectPlate {
        id: mirrorPlate
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumWidth: Math.round(180 * root.d)
        Layout.minimumHeight: Math.round((root.embeddedLive ? 380 : 160) * root.d)
        implicitHeight: root.embeddedLive
            ? Math.max(Math.round(390 * root.d), Math.min(Math.round(450 * root.d), Math.round((Math.max(185, width) - Math.round(10 * root.d)) / root.phoneAspect) + Math.round(10 * root.d)))
            : Math.round(180 * root.d)
        radius: ConnectStyle.radiusCard
        color: ConnectStyle.formPlate

        Behavior on implicitHeight {
            enabled: ConnectStyle.motionEnabled
            NumberAnimation {
                duration: ConnectStyle.morphDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: ConnectStyle.morphCurve
            }
        }

        // Idle or external-window card content
        Rectangle {
            visible: !root.embeddedLive
            anchors.top: parent.top
            anchors.topMargin: Math.round(10 * root.d)
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.round(32 * root.d)
            height: Math.round(3.5 * root.d)
            radius: ConnectStyle.pillRadius(height)
            color: ConnectStyle.hairline
        }

        Column {
            visible: !root.embeddedLive
            anchors.centerIn: parent
            width: parent.width - Math.round(24 * root.d)
            spacing: Math.round(10 * root.d)

            ConnectSquircle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.round(40 * root.d)
                height: width
                glyph: AndroidState.mirrorRunning ? "cast_connected" : (AndroidState.connected ? "phone_android" : "phonelink_off")
                tint: AndroidState.connected ? ConnectStyle.accent : ConnectStyle.gray
            }

            Column {
                width: parent.width
                spacing: Math.round(2 * root.d)

                StyledText {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: AndroidState.mirrorRunning
                        ? Translation.tr("Mirror active in window")
                        : (AndroidState.connected ? AndroidState.deviceName : Translation.tr("No device connected"))
                    color: ConnectStyle.text
                    font.family: ConnectStyle.fontTitle
                    font.pixelSize: ConnectStyle.typeBody
                    font.weight: ConnectStyle.weight(Font.Bold)
                }

                StyledText {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: {
                        if (AndroidState.mirrorRunning)
                            return AndroidState.deviceName
                        if (AndroidState.hasAdb)
                            return AndroidState.selectedSerial
                        if (AndroidState.hasKde)
                            return AndroidState.deviceIp.length > 0 ? `KDE Connect • ${AndroidState.deviceIp}` : "KDE Connect"
                        return Translation.tr("Connect via USB or Wireless ADB")
                    }
                    color: ConnectStyle.subtext
                    font.family: ConnectStyle.fontMain
                    font.pixelSize: ConnectStyle.typeCaption
                }
            }

            RowLayout {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(implicitWidth, parent.width)
                spacing: Math.round(6 * root.d)

                ConnectButton {
                    Layout.fillWidth: true
                    Layout.maximumWidth: implicitWidth
                    emphasized: AndroidState.connected
                    selected: AndroidState.mirrorRunning
                    enabled: AndroidState.connected
                    opacity: AndroidState.connected ? 1.0 : 0.55
                    text: {
                        if (AndroidState.mirrorRunning)
                            return Translation.tr("Stop mirror")
                        if (!AndroidState.hasAdb && AndroidState.hasKde)
                            return Translation.tr("Pair ADB for mirror")
                        return Translation.tr("Start mirror")
                    }
                    onClicked: AndroidState.openScrcpyWindow()
                }

                ConnectIconButton {
                    visible: AndroidState.mirrorRunning
                    Layout.preferredWidth: Math.round(32 * root.d)
                    Layout.preferredHeight: Math.round(32 * root.d)
                    implicitWidth: Math.round(32 * root.d)
                    implicitHeight: Math.round(32 * root.d)
                    iconSize: Math.round(16 * root.d)
                    quiet: false
                    materialIcon: "screenshot_monitor"
                    Accessible.name: Translation.tr("Embed mirror here")
                    onClicked: AndroidState.embedMirror()
                }

                ConnectIconButton {
                    visible: !AndroidState.mirrorRunning
                    Layout.preferredWidth: Math.round(32 * root.d)
                    Layout.preferredHeight: Math.round(32 * root.d)
                    implicitWidth: Math.round(32 * root.d)
                    implicitHeight: Math.round(32 * root.d)
                    iconSize: Math.round(16 * root.d)
                    quiet: false
                    materialIcon: "screenshot_monitor"
                    selected: AndroidState.mirrorInPanel
                    Accessible.name: Translation.tr("Mirror inside panel")
                    onClicked: AndroidState.mirrorInPanel = !AndroidState.mirrorInPanel
                }

                ConnectIconButton {
                    visible: !AndroidState.mirrorRunning && !AndroidState.mirrorInPanel
                    Layout.preferredWidth: Math.round(32 * root.d)
                    Layout.preferredHeight: Math.round(32 * root.d)
                    implicitWidth: Math.round(32 * root.d)
                    implicitHeight: Math.round(32 * root.d)
                    iconSize: Math.round(16 * root.d)
                    quiet: false
                    materialIcon: "picture_in_picture_alt"
                    selected: AndroidState.mirrorFloating
                    Accessible.name: Translation.tr("Floating mirror")
                    onClicked: AndroidState.mirrorFloating = !AndroidState.mirrorFloating
                }
            }
        }

        // Embedded live 60 FPS GPU-captured Android screen inside the panel
        Item {
            id: liveWrapper
            visible: root.embeddedLive
            anchors.fill: parent
            anchors.margins: Math.round(5 * root.d)

            ClippingRectangle {
                id: liveStage
                anchors.centerIn: parent
                width: Math.round(Math.min(liveWrapper.width, liveWrapper.height * root.phoneAspect))
                height: Math.round(liveStage.width / root.phoneAspect)
                radius: ConnectStyle.isAnsi ? 0 : Math.max(10, ConnectStyle.radiusCard - Math.round(4 * root.d))
                color: "#0A0B0E" // literal: dark bezel backdrop for phone display

                LiveWindowCapture {
                    id: liveCap
                    anchors.fill: parent
                    windowId: AndroidState.scrcpyWindowId
                    active: AndroidState.open && root.embeddedLive
                    live: true
                    fillMode: Image.PreserveAspectCrop
                    settleMs: 0
                }

                // Connecting state until first GPU frame arrives
                Column {
                    visible: !liveCap.streaming
                    anchors.centerIn: parent
                    width: parent.width - Math.round(20 * root.d)
                    spacing: Math.round(8 * root.d)

                    MaterialSymbol {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "cast_connected"
                        iconSize: Math.round(28 * root.d)
                        color: "#F5F6F8" // literal: light ink on dark phone bezel
                    }

                    StyledText {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        text: Translation.tr("Starting live mirror...")
                        color: "#D0D4DC" // literal: muted light ink on dark phone bezel
                        font.family: ConnectStyle.fontMain
                        font.pixelSize: ConnectStyle.typeCaption
                    }
                }

                // Full-frame interactive touch & gesture overlay matching exact phone bounds
                Item {
                    id: touchBox
                    anchors.fill: parent

                    Rectangle {
                        id: tapDot
                        property real fx: 0
                        property real fy: 0
                        x: fx - width / 2
                        y: fy - height / 2
                        width: Math.round(22 * root.d)
                        height: width
                        radius: width / 2
                        color: ConnectStyle.accentFill
                        opacity: 0
                        scale: 0.4

                        ParallelAnimation {
                            id: tapAnim
                            NumberAnimation { target: tapDot; property: "opacity"; from: 0.7; to: 0; duration: 240; easing.type: Easing.OutQuad }
                            NumberAnimation { target: tapDot; property: "scale"; from: 0.4; to: 1.5; duration: 240; easing.type: Easing.OutCubic }
                        }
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
                            tapDot.fx = mouse.x
                            tapDot.fy = mouse.y
                            tapAnim.restart()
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
                            const dx = mouse.x - downX
                            const dy = mouse.y - downY
                            const dist = Math.hypot(dx, dy)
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
                }

                // Floating HUD overlay controls on top-right of embedded phone screen
                Rectangle {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: Math.round(6 * root.d)
                    width: hudRow.implicitWidth + Math.round(8 * root.d)
                    height: Math.round(26 * root.d)
                    radius: ConnectStyle.pillRadius(height)
                    color: "#B80F1013" // literal: dark translucent HUD pill over live phone video

                    Row {
                        id: hudRow
                        anchors.centerIn: parent
                        spacing: Math.round(2 * root.d)

                        MouseArea {
                            width: Math.round(22 * root.d)
                            height: width
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                AndroidState.mirrorKeyboardOpen = !AndroidState.mirrorKeyboardOpen
                                if (AndroidState.mirrorKeyboardOpen) remoteKbInput.forceActiveFocus()
                            }

                            MaterialSymbol {
                                anchors.centerIn: parent
                                text: "keyboard"
                                iconSize: Math.round(14 * root.d)
                                color: AndroidState.mirrorKeyboardOpen ? ConnectStyle.accent : "#F5F6F8" // literal: light icon on dark HUD pill
                            }
                        }

                        MouseArea {
                            width: Math.round(22 * root.d)
                            height: width
                            cursorShape: Qt.PointingHandCursor
                            onClicked: AndroidState.popOutMirror()

                            MaterialSymbol {
                                anchors.centerIn: parent
                                text: "open_in_new"
                                iconSize: Math.round(13 * root.d)
                                color: "#F5F6F8" // literal: light icon on dark HUD pill
                            }
                        }

                        MouseArea {
                            width: Math.round(22 * root.d)
                            height: width
                            cursorShape: Qt.PointingHandCursor
                            onClicked: AndroidState.stopMirror()

                            MaterialSymbol {
                                anchors.centerIn: parent
                                text: "stop_circle"
                                iconSize: Math.round(14 * root.d)
                                color: "#FF7B72" // literal: danger icon on dark HUD pill
                            }
                        }
                    }
                }
            }
        }
    }

    RowLayout {
        id: remoteKbRow
        visible: root.embeddedLive && AndroidState.mirrorKeyboardOpen
        Layout.fillWidth: true
        spacing: Math.round(4 * root.d)

        ConnectPlate {
            Layout.fillWidth: true
            implicitHeight: Math.round(30 * root.d)
            radius: ConnectStyle.radiusRow
            color: ConnectStyle.fillQuiet

            TextInput {
                id: remoteKbInput
                anchors.fill: parent
                anchors.leftMargin: Math.round(8 * root.d)
                anchors.rightMargin: Math.round(8 * root.d)
                verticalAlignment: TextInput.AlignVCenter
                color: ConnectStyle.text
                font.family: ConnectStyle.fontMain
                font.pixelSize: ConnectStyle.typeCaption
                clip: true
                onAccepted: {
                    AndroidState.sendRemoteText(remoteKbInput.text, true)
                    remoteKbInput.text = ""
                }

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: remoteKbInput.text.length === 0 && !remoteKbInput.activeFocus
                    text: Translation.tr("Type on phone...")
                    color: ConnectStyle.muted
                    font.family: ConnectStyle.fontMain
                    font.pixelSize: ConnectStyle.typeCaption
                }
            }
        }

        ConnectIconButton {
            implicitWidth: Math.round(28 * root.d)
            implicitHeight: Math.round(28 * root.d)
            iconSize: Math.round(14 * root.d)
            quiet: false
            materialIcon: "backspace"
            Accessible.name: Translation.tr("Backspace")
            onClicked: AndroidState.sendRemoteBackspace()
        }

        ConnectIconButton {
            implicitWidth: Math.round(28 * root.d)
            implicitHeight: Math.round(28 * root.d)
            iconSize: Math.round(14 * root.d)
            emphasized: true
            materialIcon: "send"
            Accessible.name: Translation.tr("Send")
            onClicked: {
                AndroidState.sendRemoteText(remoteKbInput.text, false)
                remoteKbInput.text = ""
            }
        }
    }

    RowLayout {
        id: navRow
        visible: AndroidState.showNavButtons
        Layout.fillWidth: true
        spacing: Math.round(6 * root.d)

        Repeater {
            model: [
                { icon: "arrow_back", key: "KEYCODE_BACK", label: "Back" },
                { icon: "radio_button_unchecked", key: "KEYCODE_HOME", label: "Home" },
                { icon: "crop_square", key: "KEYCODE_APP_SWITCH", label: "Recents" }
            ]

            delegate: ConnectButton {
                id: navBtn
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: Math.round(32 * root.d)
                Accessible.name: Translation.tr(navBtn.modelData.label)
                onClicked: AndroidState.sendKeyEvent(navBtn.modelData.key)

                MaterialSymbol {
                    anchors.centerIn: parent
                    text: navBtn.modelData.icon
                    iconSize: Math.round(16 * root.d)
                    color: navBtn.foreground
                }
            }
        }
    }
}
