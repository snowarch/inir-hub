pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.silknir.core
import qs.modules.silknir.capsules

// Audio, Input & Display Brightness section for SiLKNiR Quick Panel.
// Output/input device dropdowns are lazy-loaded under Loader (zero cost when collapsed).
Rectangle {
    id: root

    property var targetScreen: null
    property bool outExpanded: false
    property bool inExpanded: false

    readonly property bool isMuted: Audio.sink?.audio?.muted ?? false
    readonly property real volumeCeiling: Math.max(1.0, Number(Audio.ceiling ?? 1.0))
    readonly property var brightnessMonitor: root.targetScreen
        ? Brightness.getMonitorForScreen(root.targetScreen)
        : (Brightness.monitors.length > 0 ? Brightness.monitors[0] : null)
    readonly property bool brightnessAvailable: Boolean(root.brightnessMonitor && root.brightnessMonitor.ready)

    implicitHeight: audioCol.implicitHeight + 16
    radius: SilkStyle.radiusRow
    color: SilkStyle.fillQuiet
    border.width: 1
    border.color: SilkStyle.colorThread

    ColumnLayout {
        id: audioCol
        anchors.fill: parent
        anchors.margins: 8
        spacing: 6

        Text {
            text: Translation.tr("AUDIO & DISPLAY")
            font.family: SilkStyle.fontDisplay
            font.pixelSize: SilkStyle.typeMicro
            font.weight: Font.DemiBold
            font.letterSpacing: 1.0
            color: SilkStyle.colorAmber
        }

        // Output device row
        RowLayout {
            visible: SilkConfig.quickShowAudio
            Layout.fillWidth: true
            spacing: 5

            Text {
                text: root.isMuted ? "volume_off" : "volume_up"
                font.family: SilkStyle.fontIcon
                font.pixelSize: SilkStyle.typeLabel
                color: root.isMuted ? SilkStyle.colorCrimson : SilkStyle.colorAmber
            }

            Text {
                Layout.fillWidth: true
                text: Audio.friendlyDeviceName(Audio.sink)
                elide: Text.ElideRight
                font.family: SilkStyle.fontBody
                font.pixelSize: SilkStyle.typeFootnote
                color: SilkStyle.colorSilk
            }

            SilkQuickButton {
                label: root.isMuted
                    ? Translation.tr("Mute")
                    : Math.round(Number(Audio.value ?? 0) * 100) + "%"
                active: root.isMuted
                danger: root.isMuted
                interactive: Audio.ready
                onTriggered: Audio.toggleMute()
            }

            SilkQuickButton {
                visible: (Audio.outputDevices?.length ?? 0) > 1
                iconName: root.outExpanded ? "expand_less" : "expand_more"
                active: root.outExpanded
                onTriggered: root.outExpanded = !root.outExpanded
            }
        }

        SilkSlider {
            visible: SilkConfig.quickShowAudio
            Layout.fillWidth: true
            label: Translation.tr("Volume")
            value: Math.max(0, Math.min(root.volumeCeiling, Number(Audio.value ?? 0)))
            minValue: 0.0
            maxValue: root.volumeCeiling
            stepSize: 0.05
            interactive: Audio.ready
            fillColor: root.isMuted ? SilkStyle.colorMute : SilkStyle.colorAmber
            valueText: Audio.ready
                ? (root.isMuted ? Translation.tr("Mute") : Math.round(Number(Audio.value ?? 0) * 100) + "%")
                : "—"
            onMoved: nextValue => Audio.setSinkVolume(nextValue)
        }

        // Lazy output device selector
        Loader {
            Layout.fillWidth: true
            active: SilkConfig.quickShowAudio && root.outExpanded && (Audio.outputDevices?.length ?? 0) > 0
            visible: active
            sourceComponent: ColumnLayout {
                spacing: 4

                Repeater {
                    model: Audio.outputDevices ?? []

                    delegate: SilkQuickListRow {
                        id: outRow
                        required property var modelData
                        readonly property bool isCur: outRow.modelData?.id === Audio.sink?.id
                            || outRow.modelData?.id === Audio.defaultSink?.id

                        Layout.fillWidth: true
                        iconName: outRow.isCur ? "check_circle" : "volume_up"
                        label: Audio.friendlyDeviceName(outRow.modelData)
                        active: outRow.isCur
                        activeAccent: SilkStyle.colorAmber
                        onTriggered: {
                            Audio.setDefaultSink(outRow.modelData)
                            root.outExpanded = false
                        }
                    }
                }
            }
        }

        // Input (mic) device row
        RowLayout {
            visible: SilkConfig.quickShowAudio
            Layout.fillWidth: true
            spacing: 5

            Text {
                text: Audio.micMuted ? "mic_off" : "mic"
                font.family: SilkStyle.fontIcon
                font.pixelSize: SilkStyle.typeLabel
                color: Audio.micMuted ? SilkStyle.colorCrimson : SilkStyle.colorMoss
            }

            Text {
                Layout.fillWidth: true
                text: Audio.friendlyDeviceName(Audio.source)
                elide: Text.ElideRight
                font.family: SilkStyle.fontBody
                font.pixelSize: SilkStyle.typeFootnote
                color: SilkStyle.colorSilk
            }

            SilkQuickButton {
                label: Audio.micMuted
                    ? Translation.tr("Mute")
                    : Math.round(Number(Audio.micVolume ?? 0) * 100) + "%"
                active: Audio.micMuted
                danger: Audio.micMuted
                interactive: Audio.source !== null
                onTriggered: Audio.toggleMicMute()
            }

            SilkQuickButton {
                visible: (Audio.inputDevices?.length ?? 0) > 1
                iconName: root.inExpanded ? "expand_less" : "expand_more"
                active: root.inExpanded
                onTriggered: root.inExpanded = !root.inExpanded
            }
        }

        SilkSlider {
            visible: SilkConfig.quickShowAudio
            Layout.fillWidth: true
            label: Translation.tr("Microphone")
            value: Math.max(0, Math.min(1.5, Number(Audio.micVolume ?? 0)))
            minValue: 0.0
            maxValue: 1.5
            stepSize: 0.05
            interactive: Audio.source !== null
            fillColor: Audio.micMuted ? SilkStyle.colorMute : SilkStyle.colorMoss
            valueText: Audio.source !== null
                ? (Audio.micMuted ? Translation.tr("Mute") : Math.round(Number(Audio.micVolume ?? 0) * 100) + "%")
                : "—"
            onMoved: nextValue => Audio.setSourceVolume(nextValue)
        }

        // Lazy input device selector
        Loader {
            Layout.fillWidth: true
            active: SilkConfig.quickShowAudio && root.inExpanded && (Audio.inputDevices?.length ?? 0) > 0
            visible: active
            sourceComponent: ColumnLayout {
                spacing: 4

                Repeater {
                    model: Audio.inputDevices ?? []

                    delegate: SilkQuickListRow {
                        id: inRow
                        required property var modelData
                        readonly property bool isCur: inRow.modelData?.id === Audio.source?.id

                        Layout.fillWidth: true
                        iconName: inRow.isCur ? "check_circle" : "mic"
                        label: Audio.friendlyDeviceName(inRow.modelData)
                        active: inRow.isCur
                        activeAccent: SilkStyle.colorMoss
                        onTriggered: {
                            Audio.setDefaultSource(inRow.modelData)
                            root.inExpanded = false
                        }
                    }
                }
            }
        }

        // Brightness slider (shown when monitor brightness is available)
        SilkSlider {
            visible: root.brightnessAvailable && SilkConfig.quickShowBrightness
            Layout.fillWidth: true
            label: Translation.tr("Brightness")
            value: root.brightnessAvailable
                ? Math.max(0.05, Math.min(1.0, Number(root.brightnessMonitor.brightness ?? 0)))
                : 0
            minValue: 0.05
            maxValue: 1.0
            stepSize: 0.05
            interactive: root.brightnessAvailable
            fillColor: SilkStyle.colorSilk
            valueText: root.brightnessAvailable
                ? Math.round(Number(root.brightnessMonitor.brightness ?? 0) * 100) + "%"
                : "—"
            onMoved: nextValue => {
                if (root.brightnessMonitor)
                    root.brightnessMonitor.setBrightness(nextValue)
            }
        }
    }
}
