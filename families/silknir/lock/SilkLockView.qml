pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.shared.lock
import qs.modules.silknir.core
import qs.modules.silknir.frame

// Decoupled Silksong lockscreen UI (pure FocusScope without WlSessionLock).
// Zero MultiEffect/blur/shaders; bounded 1280px static wallpaper decode + Silk filigree.
FocusScope {
    id: root

    required property LockContext context
    property string screenName: ""
    property bool leaving: false
    property int recedeDuration: 0

    focus: true
    property bool ctrlHeld: false
    property bool revealPassword: false

    readonly property bool requirePasswordToPower: Config.options?.lock?.security?.requirePasswordToPower ?? true
    readonly property int batteryPct: Math.round(Math.max(0, Math.min(1, Number(Battery.percentage ?? 0))) * 100)
    readonly property var player: MprisController.activePlayer
    readonly property bool hasMedia: root.player !== null && String(MprisController.titleOf(root.player) ?? "").length > 0
    readonly property bool lyricsWanted: root.visible
        && SilkConfig.lockShowMedia
        && SilkConfig.lockShowLyrics
        && root.hasMedia
        && Boolean(MprisController.isPlaying)
        && !SilkConfig.ecoEffective
    property bool _lyricsSubscribed: false

    function _syncLyricsSubscription(): void {
        if (root.lyricsWanted && !root._lyricsSubscribed) {
            root._lyricsSubscribed = true
            LyricsService.subscribe(root)
        } else if (!root.lyricsWanted && root._lyricsSubscribed) {
            root._lyricsSubscribed = false
            LyricsService.unsubscribe(root)
        }
    }

    onLyricsWantedChanged: root._syncLyricsSubscription()
    Component.onDestruction: {
        if (root._lyricsSubscribed) {
            root._lyricsSubscribed = false
            LyricsService.unsubscribe(root)
        }
    }

    readonly property string activeLyric: (root.lyricsWanted && LyricsService.status === "ok")
        ? String(LyricsService.slots?.[LyricsService.before] ?? "").trim()
        : ""
    readonly property string nextLyric: (root.lyricsWanted && LyricsService.status === "ok")
        ? String(LyricsService.slots?.[LyricsService.before + 1] ?? "").trim()
        : ""
    readonly property string targetActionLabel: {
        if (root.context.targetAction === LockContext.ActionEnum.Poweroff)
            return Translation.tr("Enter password to power off")
        if (root.context.targetAction === LockContext.ActionEnum.Reboot)
            return Translation.tr("Enter password to reboot")
        return ""
    }

    function submitUnlock(): void {
        if (root.context.unlockInProgress) return
        root.context.tryUnlock(root.ctrlHeld)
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
        if (root.context.currentText.length > 0)
            root.context.tryUnlock(root.ctrlHeld)
        else
            passwordInput.forceActiveFocus()
    }

    Component.onCompleted: {
        root._syncLyricsSubscription()
        Qt.callLater(() => passwordInput.forceActiveFocus())
    }

    Connections {
        target: root.context
        function onShouldReFocus(): void { passwordInput.forceActiveFocus() }
        function onCurrentTextChanged(): void {
            if (passwordInput.text !== root.context.currentText)
                passwordInput.text = root.context.currentText
        }
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Control) root.ctrlHeld = true
        if (event.key === Qt.Key_Escape && root.context.targetAction !== LockContext.ActionEnum.Unlock) {
            root.context.resetTargetAction()
            event.accepted = true
        }
    }
    Keys.onReleased: event => {
        if (event.key === Qt.Key_Control) root.ctrlHeld = false
    }

    // Configurable lockscreen backdrop ("desktop" | "custom" | "colour", blur, scrim, GIF/video)
    SilkLockBackdrop {
        anchors.fill: parent
        screenName: root.screenName
        active: root.visible && !root.leaving
    }

    // Perimeter Silk thread border + corners
    Rectangle {
        anchors.fill: parent
        anchors.topMargin: SilkStyle.frameMarginVertical
        anchors.bottomMargin: SilkStyle.frameMarginVertical
        anchors.leftMargin: SilkStyle.frameMarginHorizontal
        anchors.rightMargin: SilkStyle.frameMarginHorizontal
        radius: SilkStyle.radiusPanel
        color: "transparent"
        border.width: 1
        border.color: root.context.showFailure
            ? ColorUtils.applyAlpha(SilkStyle.colorCrimson, 0.72)
            : SilkStyle.colorThread
    }

    SilkCorner {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.leftMargin: SilkStyle.frameCornerMarginHorizontal
        anchors.topMargin: SilkStyle.frameCornerMarginVertical
        visible: root.visible && SilkConfig.frameShowCorners
        opacity: SilkStyle.ornamentOpacity
        strokeColor: root.context.showFailure ? SilkStyle.colorCrimson : SilkStyle.colorSilk
    }

    SilkCorner {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: SilkStyle.frameCornerMarginHorizontal
        anchors.bottomMargin: SilkStyle.frameCornerMarginVertical
        flipped: true
        visible: root.visible && SilkConfig.frameShowCorners
        opacity: SilkStyle.ornamentOpacity
        strokeColor: root.context.showFailure ? SilkStyle.colorCrimson : SilkStyle.colorSilk
    }

    // Optional compact battery & status pill (top-right inside frame)
    Rectangle {
        visible: SilkConfig.lockShowStatus && Battery.available
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: SilkStyle.frameMarginVertical + 18
        anchors.rightMargin: SilkStyle.frameMarginHorizontal + 20
        implicitWidth: statusRow.implicitWidth + 18
        implicitHeight: 28
        radius: 14
        color: SilkStyle.panelFill(SilkConfig.panelAlpha)
        border.width: 1
        border.color: Battery.isCritical ? SilkStyle.colorCrimson : SilkStyle.colorThread

        Row {
            id: statusRow
            anchors.centerIn: parent
            spacing: 6

            Text {
                text: Battery.isCharging
                    ? "battery_charging_full"
                    : (root.batteryPct <= 15 ? "battery_alert" : (root.batteryPct <= 50 ? "battery_3_bar" : "battery_full"))
                font.family: SilkStyle.fontIcon
                font.pixelSize: SilkStyle.typeMeta
                color: Battery.isCritical
                    ? SilkStyle.colorCrimson
                    : (Battery.isCharging ? SilkStyle.colorMoss : SilkStyle.colorAmber)
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                text: root.batteryPct + "%"
                font.family: SilkStyle.fontMono
                font.pixelSize: SilkStyle.typeFootnote
                color: Battery.isCritical ? SilkStyle.colorCrimson : SilkStyle.colorSilk
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    // Center lock column: clock + crest + password card
    ColumnLayout {
        anchors.centerIn: parent
        width: Math.min(380, Math.max(280, root.width - 96))
        spacing: 16

        // Display clock
        ColumnLayout {
            visible: SilkConfig.lockShowClock
            Layout.fillWidth: true
            spacing: 4

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: DateTime.timeDisplay
                font.family: SilkStyle.fontDisplay
                font.pixelSize: SilkStyle.typeHero * 2
                font.letterSpacing: 3.0
                color: SilkStyle.colorSilk
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: DateTime.date
                font.family: SilkStyle.fontBody
                font.pixelSize: SilkStyle.typeLabel
                color: SilkStyle.colorBone
            }
        }

        SilkCrest {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 168
            implicitHeight: 20
            visible: root.visible && SilkConfig.frameShowCrest
            opacity: SilkStyle.ornamentOpacity
            strokeColor: root.context.showFailure ? SilkStyle.colorCrimson : SilkStyle.colorSilk
        }

        // Dark-glass auth card
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: authCol.implicitHeight + 32
            radius: SilkStyle.radiusPanel
            color: SilkStyle.panelFill(Math.max(82, SilkConfig.panelAlpha))
            border.width: 1
            border.color: root.context.showFailure
                ? ColorUtils.applyAlpha(SilkStyle.colorCrimson, 0.78)
                : SilkStyle.colorPanelBorder

            ColumnLayout {
                id: authCol
                anchors.fill: parent
                anchors.margins: 16
                spacing: 12

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: String(SystemInfo.username ?? "") + " · " + String(SystemInfo.hostname ?? "")
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeFootnote
                    color: SilkStyle.colorMute
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    radius: SilkStyle.radiusRow
                    color: ColorUtils.applyAlpha(SilkStyle.colorVoid, 0.88)
                    border.width: 1
                    border.color: root.context.showFailure
                        ? SilkStyle.colorCrimson
                        : (passwordInput.activeFocus ? SilkStyle.colorAmber : SilkStyle.colorThread)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 8
                        spacing: 6

                        Text {
                            text: root.context.unlockInProgress ? "hourglass_top" : "lock"
                            font.family: SilkStyle.fontIcon
                            font.pixelSize: SilkStyle.typeLabel
                            color: root.context.showFailure ? SilkStyle.colorCrimson : SilkStyle.colorAmber
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.right: parent.right
                                visible: passwordInput.text.length === 0
                                text: root.targetActionLabel.length > 0
                                    ? root.targetActionLabel
                                    : Translation.tr("Enter password")
                                elide: Text.ElideRight
                                font.family: SilkStyle.fontBody
                                font.pixelSize: SilkStyle.typeMeta
                                color: SilkStyle.colorMute
                            }

                            TextInput {
                                id: passwordInput
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.right: parent.right
                                clip: true
                                enabled: !root.context.unlockInProgress
                                color: SilkStyle.colorSilk
                                selectionColor: ColorUtils.applyAlpha(SilkStyle.colorAmber, 0.35)
                                selectedTextColor: SilkStyle.colorSilk
                                font.family: SilkStyle.fontMono
                                font.pixelSize: SilkStyle.typeLabel
                                echoMode: root.revealPassword ? TextInput.Normal : TextInput.Password
                                passwordCharacter: "•"
                                onTextChanged: {
                                    if (root.context.currentText !== text)
                                        root.context.currentText = text
                                }
                                onAccepted: root.submitUnlock()
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 26
                            Layout.preferredHeight: 26
                            radius: SilkStyle.radiusChip
                            color: eyeMa.containsMouse ? SilkStyle.fillHover : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: root.revealPassword ? "visibility_off" : "visibility"
                                font.family: SilkStyle.fontIcon
                                font.pixelSize: SilkStyle.typeMeta
                                color: SilkStyle.colorMute
                            }

                            MouseArea {
                                id: eyeMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.revealPassword = !root.revealPassword
                            }
                        }
                    }
                }

                Text {
                    visible: root.context.showFailure || root.context.unlockInProgress
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: root.context.unlockInProgress
                        ? Translation.tr("Unlocking…")
                        : Translation.tr("Authentication failed")
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeFootnote
                    color: root.context.showFailure ? SilkStyle.colorCrimson : SilkStyle.colorAmber
                }

                // Compact power actions
                RowLayout {
                    visible: SilkConfig.lockShowPowerActions
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 12

                    Repeater {
                        model: [
                            { id: "suspend", icon: "bedtime", active: false },
                            { id: "reboot", icon: "restart_alt", active: root.context.targetAction === LockContext.ActionEnum.Reboot },
                            { id: "poweroff", icon: "power_settings_new", active: root.context.targetAction === LockContext.ActionEnum.Poweroff }
                        ]

                        Rectangle {
                            id: pBtn
                            required property var modelData
                            implicitWidth: 32
                            implicitHeight: 32
                            radius: 16
                            color: pBtn.modelData.active
                                ? ColorUtils.applyAlpha(SilkStyle.colorCrimson, 0.28)
                                : (pMa.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet)
                            border.width: 1
                            border.color: pBtn.modelData.active ? SilkStyle.colorCrimson : SilkStyle.colorThread

                            Text {
                                anchors.centerIn: parent
                                text: pBtn.modelData.icon
                                font.family: SilkStyle.fontIcon
                                font.pixelSize: SilkStyle.typeLabel
                                color: pBtn.modelData.active ? SilkStyle.colorCrimson : SilkStyle.colorBone
                            }

                            MouseArea {
                                id: pMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (pBtn.modelData.id === "suspend") Session.suspend()
                                    else if (pBtn.modelData.id === "reboot") root.triggerPowerAction(LockContext.ActionEnum.Reboot)
                                    else root.triggerPowerAction(LockContext.ActionEnum.Poweroff)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Optional synced lyrics pill above MPRIS controls (off by default via SilkConfig.lockShowLyrics)
    Rectangle {
        visible: root.activeLyric.length > 0
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: mediaPill.top
        anchors.bottomMargin: 8
        width: Math.min(420, root.width - 120)
        implicitHeight: lyricCol.implicitHeight + 14
        radius: SilkStyle.radiusRow
        color: SilkStyle.panelFill(SilkConfig.panelAlpha)
        border.width: 1
        border.color: ColorUtils.applyAlpha(SilkStyle.colorAmber, 0.45)

        ColumnLayout {
            id: lyricCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: 8
            spacing: 2

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: root.activeLyric
                font.family: SilkStyle.fontBody
                font.pixelSize: SilkStyle.typeMeta
                font.weight: Font.DemiBold
                color: SilkStyle.colorAmber
            }

            Text {
                visible: root.nextLyric.length > 0
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: root.nextLyric
                font.family: SilkStyle.fontBody
                font.pixelSize: SilkStyle.typeMicro
                color: SilkStyle.colorMute
            }
        }
    }

    // Lightweight bottom MPRIS control pill (only when a player is active and enabled)
    Rectangle {
        id: mediaPill
        visible: root.hasMedia && SilkConfig.lockShowMedia
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: SilkStyle.frameMarginVertical + 24
        width: Math.min(340, root.width - 120)
        implicitHeight: 46
        radius: SilkStyle.radiusPlate
        color: SilkStyle.panelFill(SilkConfig.panelAlpha)
        border.width: 1
        border.color: SilkStyle.colorThread

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 10
            spacing: 10

            Text {
                text: "music_note"
                font.family: SilkStyle.fontIcon
                font.pixelSize: SilkStyle.typeTitle
                color: SilkStyle.colorAmber
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Text {
                    Layout.fillWidth: true
                    text: root.hasMedia ? String(MprisController.titleOf(root.player) ?? "") : ""
                    elide: Text.ElideRight
                    font.family: SilkStyle.fontDisplay
                    font.pixelSize: SilkStyle.typeFootnote
                    color: SilkStyle.colorSilk
                }

                Text {
                    Layout.fillWidth: true
                    text: root.hasMedia ? String(MprisController.artistOf(root.player) ?? "") : ""
                    elide: Text.ElideRight
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeMicro
                    color: SilkStyle.colorMute
                }
            }

            Repeater {
                model: [
                    { id: "prev", icon: "skip_previous" },
                    { id: "toggle", icon: MprisController.isPlaying ? "pause" : "play_arrow" },
                    { id: "next", icon: "skip_next" }
                ]

                Rectangle {
                    id: mBtn
                    required property var modelData
                    implicitWidth: 26
                    implicitHeight: 26
                    radius: 13
                    color: mMa.containsMouse ? SilkStyle.fillHover : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: mBtn.modelData.icon
                        font.family: SilkStyle.fontIcon
                        font.pixelSize: SilkStyle.typeLabel
                        color: SilkStyle.colorSilk
                    }

                    MouseArea {
                        id: mMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (mBtn.modelData.id === "prev") MprisController.previous()
                            else if (mBtn.modelData.id === "toggle") MprisController.togglePlaying()
                            else MprisController.next()
                        }
                    }
                }
            }
        }
    }
}
