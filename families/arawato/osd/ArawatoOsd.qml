pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.UPower
import qs
import qs.services
import qs.modules.common
import qs.modules.arawato.style

Scope {
    id: root

    property bool bootReady: false
    property bool shown: false
    property string kind: "volume"
    property real level: 0.0
    property bool muted: false
    property string powerLabel: ""

    Timer {
        id: bootGuard
        interval: 1500
        running: true
        onTriggered: root.bootReady = true
    }

    Timer {
        id: hideTimer
        interval: 1600
        onTriggered: root.shown = false
    }

    function triggerVolume(): void {
        if (!root.bootReady) return
        root.kind = "volume"
        root.muted = Boolean(Audio.sink?.audio?.muted ?? false)
        root.level = Math.max(0, Math.min(1.5, Number(Audio.value ?? 0)))
        root.shown = true
        hideTimer.restart()
    }

    function triggerBrightness(): void {
        if (!root.bootReady) return
        const mon = Brightness.monitors.length > 0 ? Brightness.monitors[0] : null
        root.kind = "brightness"
        root.muted = false
        root.level = Math.max(0, Math.min(1, Number(mon?.brightness ?? 0)))
        root.shown = true
        hideTimer.restart()
    }

    function triggerPowerProfile(): void {
        if (!root.bootReady || !(ArawatoStyle.cfg?.osd?.powerProfile ?? false)) return
        root.kind = "power"
        root.muted = false
        if (PowerProfiles.profile === PowerProfile.PowerSaver) { root.level = 0.34; root.powerLabel = "SAVER" }
        else if (PowerProfiles.profile === PowerProfile.Performance) { root.level = 1.0; root.powerLabel = "PERF" }
        else { root.level = 0.67; root.powerLabel = "BAL" }
        root.shown = true
        hideTimer.restart()
    }

    Connections {
        target: Audio
        function onLastUserChangeChanged(): void { root.triggerVolume() }
    }

    Connections {
        target: Brightness
        function onLastUserChangeChanged(): void { root.triggerBrightness() }
        function onBrightnessChanged(): void { root.triggerBrightness() }
    }

    Connections {
        target: (ArawatoStyle.cfg?.osd?.powerProfile ?? false) && PowerProfilePersistence.available ? PowerProfiles : null
        function onProfileChanged(): void { root.triggerPowerProfile() }
    }

    Variants {
        model: root.shown ? Quickshell.screens : []

        PanelWindow {
            id: osdWin
            required property ShellScreen modelData

            property real reveal: 1.0
            NumberAnimation {
                id: openAnim
                target: osdWin
                property: "reveal"
                from: 0.0
                to: 1.0
                duration: ArawatoStyle.panelTransitionDuration
                easing.type: Easing.OutCubic
            }
            Component.onCompleted: {
                if (ArawatoStyle.panelTransitionsEnabled) {
                    osdWin.reveal = 0.0
                    openAnim.start()
                } else {
                    osdWin.reveal = 1.0
                }
            }

            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:arawato-osd"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}

            anchors {
                bottom: true
                left: true
                right: true
            }
            implicitHeight: 96

            Rectangle {
                id: box
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: ArawatoStyle.barHeight + ArawatoStyle.barMargin * 2 + 14
                width: 310
                height: 54
                color: ArawatoStyle.panelSurface
                border.width: ArawatoStyle.borderWidth
                border.color: root.muted ? ArawatoStyle.dim : ArawatoStyle.crimson
                opacity: osdWin.reveal
                transform: Translate {
                    y: (1.0 - osdWin.reveal) * 7
                }

                Rectangle {
                    visible: ArawatoStyle.glowEnabled && !root.muted
                    anchors.fill: parent
                    anchors.margins: -2
                    color: "transparent"
                    border.width: 2
                    border.color: ArawatoStyle.neonGlowStrong
                }

                Rectangle {
                    anchors.top: parent.top
                    anchors.topMargin: -8
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    width: osdTag.implicitWidth + 8
                    height: 16
                    color: ArawatoStyle.carbon
                    Text {
                        id: osdTag
                        anchors.centerIn: parent
                        text: root.kind === "volume"
                            ? (root.muted ? "┤ VOL.MUTED ├" : "┤ VOL.OUT ├")
                            : (root.kind === "power" ? "┤ PWR.PROFILE ├" : "┤ LUM.DISP ├")
                        color: root.muted ? ArawatoStyle.mute : ArawatoStyle.crimson
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textMicro
                        font.bold: true
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    anchors.topMargin: 13
                    spacing: 10

                    Row {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 2
                        Repeater {
                            model: 20
                            delegate: Rectangle {
                                required property int index
                                readonly property real threshold: (index + 1) / 20.0
                                readonly property bool filled: !root.muted && root.level >= threshold - 0.02
                                width: Math.max(4, Math.floor((parent.width - 38) / 20))
                                height: parent.height
                                color: filled ? ArawatoStyle.crimson : ArawatoStyle.carbon
                                border.width: 1
                                border.color: filled ? ArawatoStyle.crimson : ArawatoStyle.dim
                            }
                        }
                    }

                    Text {
                        text: root.kind === "power"
                            ? root.powerLabel
                            : (root.muted ? "MUTE" : (String(Math.round(root.level * 100)).padStart(3, "0") + "%"))
                        color: root.muted ? ArawatoStyle.mute : ArawatoStyle.bone
                        font.family: ArawatoStyle.fontDisplay
                        font.pixelSize: Math.round(24 * ArawatoStyle.fontScale)
                    }
                }
            }
        }
    }
}
