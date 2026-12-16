pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import qs
import qs.services
import qs.modules.common
import qs.modules.shared.lock
import qs.modules.arawato.style

// Lightweight cyber-TUI lock surface for aRaWaTo (zero MultiEffect/blur shaders, N100 safe).
FocusScope {
    id: root

    required property LockContext context
    property string screenName: ""
    property bool leaving: false

    focus: true
    property bool ctrlHeld: false
    property bool hasAttemptedUnlock: false

    readonly property bool requirePasswordToPower: Config.options?.lock?.security?.requirePasswordToPower ?? true
    readonly property bool enableAnimation: (Config.options?.lock?.enableAnimation ?? false) && ArawatoStyle.animationsEnabled
    readonly property string _wallpaperSource: Config.options?.background?.wallpaperPath ?? ""
    readonly property bool wallpaperIsGif: _wallpaperSource.toLowerCase().endsWith(".gif")
    readonly property string _staticWallpaperPath: Wallpapers.stillUrlFor(_wallpaperSource)

    function wakeIfNeeded(): bool {
        if (!Brightness.asleep) return false
        Brightness.restoreAfterWake()
        return true
    }

    function triggerPowerAction(actionEnum: var): void {
        if (!root.requirePasswordToPower) {
            if (actionEnum === LockContext.ActionEnum.Poweroff) Session.poweroff()
            else if (actionEnum === LockContext.ActionEnum.Reboot) Session.reboot()
            return
        }
        if (root.context.targetAction === actionEnum) {
            root.context.resetTargetAction()
            passwordInput.forceActiveFocus()
            return
        }
        root.context.targetAction = actionEnum
        if (root.context.currentText.length > 0) {
            root.hasAttemptedUnlock = true
            root.context.tryUnlock(root.ctrlHeld)
        } else {
            passwordInput.forceActiveFocus()
        }
    }

    Connections {
        target: root.context
        function onShouldReFocus(): void {
            passwordInput.forceActiveFocus()
        }
    }

    Component.onCompleted: Qt.callLater(() => passwordInput.forceActiveFocus())

    // Solid carbon base
    Rectangle {
        anchors.fill: parent
        color: ArawatoStyle.carbon
        z: -3
    }

    // Still wallpaper (no GPU blur shader; clean carbon scrim ensures legibility)
    Image {
        id: staticBgSource
        anchors.fill: parent
        source: !root.wallpaperIsGif ? root._staticWallpaperPath : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        visible: !root.wallpaperIsGif && status === Image.Ready
        z: -3
    }

    AnimatedImage {
        id: gifBgSource
        anchors.fill: parent
        source: root.wallpaperIsGif ? root._wallpaperSource : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        playing: root.visible && root.enableAnimation && !Wallpapers.batteryPauseActive
        visible: root.wallpaperIsGif && status === AnimatedImage.Ready
        z: -3
    }

    // Flat carbon scrim (zero shaders)
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(ArawatoStyle.carbon.r, ArawatoStyle.carbon.g, ArawatoStyle.carbon.b, 0.56)
        z: -1
    }

    MouseArea {
        anchors.fill: parent
        onClicked: {
            if (!root.wakeIfNeeded())
                passwordInput.forceActiveFocus()
        }
    }

    // TUI top status bar
    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 18
        height: 30
        color: ArawatoStyle.panelSurface
        border.width: 1
        border.color: ArawatoStyle.dim

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 12

            Text {
                text: "┤ SESSION LOCK :: " + (SystemInfo.username || Quickshell.env("USER") || "USER").toUpperCase()
                    + (root.screenName.length > 0 ? (" @ " + root.screenName) : "") + " ├"
                color: ArawatoStyle.crimson
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
                font.bold: true
            }

            Item { Layout.fillWidth: true }

            Text {
                visible: root.context.fingerprintsConfigured
                text: "[FP:READY]"
                color: ArawatoStyle.ok
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
            }

            Text {
                visible: UPower.displayDevice?.isPresent ?? false
                text: "BAT " + Math.round((UPower.displayDevice?.percentage ?? 0) * 100) + "%"
                color: ArawatoStyle.bone
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
            }

            Text {
                text: "VOL " + Math.round(Audio.value * 100) + "%"
                color: ArawatoStyle.mute
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
            }
        }
    }

    // Central TUI auth panel
    Rectangle {
        id: authPanel
        anchors.centerIn: parent
        width: Math.min(448, parent.width - 36)
        height: authCol.implicitHeight + 28
        color: ArawatoStyle.panelSurface
        border.width: 1
        border.color: (GlobalStates.screenUnlockFailed || root.context.showFailure) ? "#FF3B4E" : ArawatoStyle.crimson // literal: unlock error alert

        Rectangle {
            visible: ArawatoStyle.doubleBorder
            anchors.fill: parent
            anchors.margins: 3
            color: "transparent"
            border.width: 1
            border.color: ArawatoStyle.dim
        }

        ColumnLayout {
            id: authCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 14
            spacing: 10

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatTime(DateTime.clock.date, ArawatoStyle.lowPower ? "HH:mm" : "HH:mm:ss")
                color: ArawatoStyle.bone
                font.family: ArawatoStyle.fontDisplay
                font.pixelSize: Math.round(54 * ArawatoStyle.fontScale)
                font.letterSpacing: 3
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatDate(DateTime.clock.date, "dddd dd MMM yyyy").toUpperCase()
                color: ArawatoStyle.crimson
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
                font.bold: true
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: ArawatoStyle.dim }

            Text {
                Layout.fillWidth: true
                text: {
                    if (root.context.targetAction === LockContext.ActionEnum.Poweroff)
                        return Translation.tr("[!] AUTH REQUIRED TO POWER OFF")
                    if (root.context.targetAction === LockContext.ActionEnum.Reboot)
                        return Translation.tr("[!] AUTH REQUIRED TO REBOOT")
                    if (GlobalStates.screenUnlockFailed || root.context.showFailure)
                        return Translation.tr("[ERR] ACCESS DENIED - RETRY")
                    return Translation.tr("PASSKEY :: ENTER CREDENTIALS")
                }
                color: (GlobalStates.screenUnlockFailed || root.context.showFailure) ? "#FF3B4E" : ArawatoStyle.bone // literal: unlock error text
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
                font.bold: true
            }

            Rectangle {
                Layout.fillWidth: true
                height: 36
                color: ArawatoStyle.carbon
                border.width: 1
                border.color: passwordInput.activeFocus ? ArawatoStyle.crimson : ArawatoStyle.dim

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    spacing: 6

                    Text {
                        text: ">"
                        color: ArawatoStyle.crimson
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textUi
                        font.bold: true
                    }

                    TextInput {
                        id: passwordInput
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        verticalAlignment: Text.AlignVCenter
                        echoMode: TextInput.Password
                        passwordCharacter: "*"
                        focus: true
                        enabled: !root.context.unlockInProgress
                        color: ArawatoStyle.bone
                        selectionColor: ArawatoStyle.crimson
                        selectedTextColor: ArawatoStyle.inkOnAccent
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textUi

                        onTextChanged: root.context.currentText = text
                        onAccepted: {
                            if (root.context.currentText.length > 0) {
                                root.hasAttemptedUnlock = true
                                root.context.tryUnlock(root.ctrlHeld)
                            }
                        }

                        Connections {
                            target: root.context
                            function onCurrentTextChanged(): void {
                                if (passwordInput.text !== root.context.currentText)
                                    passwordInput.text = root.context.currentText
                            }
                        }

                        Keys.onPressed: event => {
                            if (root.wakeIfNeeded()) {
                                event.accepted = true
                                return
                            }
                            root.context.resetClearTimer()
                            if (event.key === Qt.Key_Control) {
                                root.ctrlHeld = true
                            } else if (event.key === Qt.Key_Escape) {
                                root.context.clearText()
                                root.context.resetTargetAction()
                            }
                        }

                        Keys.onReleased: event => {
                            if (event.key === Qt.Key_Control)
                                root.ctrlHeld = false
                        }
                    }

                    Rectangle {
                        implicitWidth: submitLbl.implicitWidth + 12
                        implicitHeight: 24
                        color: submitMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.graphite
                        border.width: 1
                        border.color: ArawatoStyle.crimsonDim

                        Text {
                            id: submitLbl
                            anchors.centerIn: parent
                            text: root.context.unlockInProgress ? "[...]" : "[ENTER]"
                            color: submitMa.containsMouse ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone
                            font.family: ArawatoStyle.fontUi
                            font.pixelSize: ArawatoStyle.textSmall
                        }

                        MouseArea {
                            id: submitMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            enabled: !root.context.unlockInProgress
                            onClicked: {
                                if (root.context.currentText.length > 0) {
                                    root.hasAttemptedUnlock = true
                                    root.context.tryUnlock(root.ctrlHeld)
                                } else {
                                    passwordInput.forceActiveFocus()
                                }
                            }
                        }
                    }
                }
            }

            ArawatoLockMedia {
                Layout.fillWidth: true
                lockVisible: root.visible
            }

            // Power controls
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Rectangle {
                    Layout.fillWidth: true
                    height: 26
                    color: suspMa.containsMouse ? ArawatoStyle.graphiteHover : ArawatoStyle.carbon
                    border.width: 1
                    border.color: ArawatoStyle.dim
                    Text { anchors.centerIn: parent; text: Translation.tr("[SLEEP]"); color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
                    MouseArea { id: suspMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Session.suspend() }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 26
                    color: root.context.targetAction === LockContext.ActionEnum.Reboot ? ArawatoStyle.crimson : (rebMa.containsMouse ? ArawatoStyle.graphiteHover : ArawatoStyle.carbon)
                    border.width: 1
                    border.color: ArawatoStyle.dim
                    Text { anchors.centerIn: parent; text: Translation.tr("[REBOOT]"); color: root.context.targetAction === LockContext.ActionEnum.Reboot ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
                    MouseArea { id: rebMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.triggerPowerAction(LockContext.ActionEnum.Reboot) }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 26
                    color: root.context.targetAction === LockContext.ActionEnum.Poweroff ? ArawatoStyle.crimson : (pwrMa.containsMouse ? ArawatoStyle.graphiteHover : ArawatoStyle.carbon)
                    border.width: 1
                    border.color: ArawatoStyle.dim
                    Text { anchors.centerIn: parent; text: Translation.tr("[POWEROFF]"); color: root.context.targetAction === LockContext.ActionEnum.Poweroff ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
                    MouseArea { id: pwrMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.triggerPowerAction(LockContext.ActionEnum.Poweroff) }
                }
            }
        }
    }
}
