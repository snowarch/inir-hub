pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import "../state"
import "../components"

ColumnLayout {
    id: root
    spacing: 12

    readonly property var voicePresets: [
        { id: "",                    label: "Auto" },
        { id: "es-MX-DaliaNeural",   label: "ES · Dalia" },
        { id: "es-MX-JorgeNeural",   label: "ES · Jorge" },
        { id: "en-US-AriaNeural",    label: "EN · Aria" },
        { id: "en-US-GuyNeural",     label: "EN · Guy" },
        { id: "fr-FR-DeniseNeural",  label: "FR · Denise" },
        { id: "de-DE-KatjaNeural",   label: "DE · Katja" },
        { id: "pt-BR-FranciscaNeural", label: "PT · Francisca" },
        { id: "ja-JP-NanamiNeural",  label: "JA · Nanami" }
    ]

    readonly property string currentVoiceLabel: {
        for (let i = 0; i < root.voicePresets.length; i++) {
            if (root.voicePresets[i].id === VoiceState.ttsVoice) return root.voicePresets[i].label
        }
        return VoiceState.ttsVoice || "Auto"
    }

    function engineAvailable(id: string): bool {
        const list = VoiceState.probeInfo.ttsEngines || []
        if (id === "auto") return list.length > 0
        return list.includes(id)
    }

    // Quick 1-click TTS sources at top (VoiceButton!)
    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        VoiceButton {
            Layout.fillWidth: true
            glyph: "content_paste"
            text: VoiceState.tr("action.readClipboard")
            onClicked: VoiceState.speakFromSource("clipboard")
        }

        VoiceButton {
            Layout.fillWidth: true
            glyph: "select_all"
            text: VoiceState.tr("action.readSelection")
            onClicked: VoiceState.speakFromSource("selection")
        }

        VoiceButton {
            visible: VoiceState.speakDraft.length > 0
            quiet: true
            text: VoiceState.tr("action.clear")
            onClicked: VoiceState.speakDraft = ""
        }
    }

    // Full-area clickable Text editor card
    VoicePlate {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 140
        radius: VoiceStyle.radiusCard
        color: VoiceStyle.fill
        lit: speakInput.activeFocus || VoiceState.phase === "speaking"

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 6

            Flickable {
                id: speakFlick
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: Math.max(height, speakInput.implicitHeight)
                clip: true

                TextEdit {
                    id: speakInput
                    width: speakFlick.width
                    height: Math.max(speakFlick.height, implicitHeight)
                    text: VoiceState.speakDraft
                    onTextChanged: if (VoiceState.speakDraft !== text) VoiceState.speakDraft = text
                    color: VoiceStyle.text
                    selectionColor: VoiceStyle.tintFill(VoiceStyle.accent)
                    selectedTextColor: VoiceStyle.text
                    font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                    font.pixelSize: VoiceStyle.typeBody
                    wrapMode: TextEdit.Wrap
                    selectByMouse: true

                    Text {
                        visible: !speakInput.text
                        width: parent.width
                        text: VoiceStyle.say(VoiceState.tr("speak.placeholder"))
                        color: VoiceStyle.muted
                        font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                        font.pixelSize: VoiceStyle.typeMeta
                        wrapMode: Text.WordWrap
                    }
                }
            }

            // Subtle telemetry footer (word count + estimated spoken duration + live speaking indicator)
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                visible: VoiceState.speakDraft.trim().length > 0 || VoiceState.phase === "speaking"

                Rectangle {
                    visible: VoiceState.phase === "speaking"
                    width: 7; height: 7; radius: VoiceStyle.isAnsi ? 0 : 4
                    color: VoiceStyle.success
                }
                Text {
                    visible: VoiceState.phase === "speaking"
                    text: VoiceStyle.say(VoiceState.tr("status.speaking"))
                    textFormat: Text.PlainText
                    color: VoiceStyle.success
                    font.family: VoiceStyle.fontMono
                    font.pixelSize: VoiceStyle.typeCaption
                    font.weight: Font.Bold
                    renderType: Text.NativeRendering
                }
                Item { Layout.fillWidth: true }
                Text {
                    readonly property int words: {
                        const t = VoiceState.speakDraft.trim()
                        return t ? t.split(/\s+/).length : 0
                    }
                    readonly property int estSec: Math.max(1, Math.round((words / (2.6 * Math.max(0.5, VoiceState.ttsSpeed)))))
                    visible: words > 0
                    text: VoiceState.tr("speak.stats", { w: words, c: VoiceState.speakDraft.length, s: estSec })
                    textFormat: Text.PlainText
                    color: VoiceStyle.muted
                    font.family: VoiceStyle.fontMono
                    font.pixelSize: VoiceStyle.typeCaption
                    renderType: Text.NativeRendering
                }
            }
        }
    }

    // Engine, Neural Voice & Speed controls card
    VoicePlate {
        Layout.fillWidth: true
        implicitHeight: ctrlRow.implicitHeight + 16
        radius: VoiceStyle.radiusCard
        color: VoiceStyle.fill

        RowLayout {
            id: ctrlRow
            anchors.fill: parent
            anchors.margins: 8
            spacing: 6

            Text {
                text: VoiceStyle.say(VoiceState.tr("speak.engine"))
                textFormat: Text.PlainText
                color: VoiceStyle.subtext
                font.pixelSize: VoiceStyle.typeCaption
                font.weight: Font.DemiBold
                renderType: Text.NativeRendering
            }

            Repeater {
                model: ["auto", "piper", "edge", "espeak"]
                delegate: MouseArea {
                    id: engBtn
                    required property string modelData
                    readonly property bool sel: VoiceState.ttsEngine === modelData
                    readonly property bool avail: root.engineAvailable(modelData)
                    implicitWidth: engRow.implicitWidth + 14
                    implicitHeight: 26
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        VoiceState.ttsEngine = modelData
                        VoiceState.saveSettings()
                    }
                    Rectangle {
                        anchors.fill: parent
                        radius: VoiceStyle.radiusButton
                        color: engBtn.sel ? VoiceStyle.tintFill(VoiceStyle.accent) : VoiceStyle.surface
                        border.width: 1
                        border.color: engBtn.sel ? VoiceStyle.accent : VoiceStyle.hairline
                        opacity: engBtn.avail || engBtn.sel ? 1.0 : 0.52
                    }
                    RowLayout {
                        id: engRow
                        anchors.centerIn: parent
                        spacing: 4
                        Rectangle {
                            visible: engBtn.modelData !== "auto" && engBtn.avail
                            width: 5; height: 5; radius: 2.5
                            color: VoiceStyle.success
                        }
                        Text {
                            text: VoiceStyle.say(engBtn.modelData.toUpperCase())
                            textFormat: Text.PlainText
                            color: engBtn.sel ? VoiceStyle.accent : (engBtn.avail ? VoiceStyle.text : VoiceStyle.muted)
                            font.family: VoiceStyle.fontMono
                            font.pixelSize: VoiceStyle.typeCaption
                            font.weight: engBtn.sel ? Font.Bold : Font.Normal
                            renderType: Text.NativeRendering
                        }
                    }
                }
            }

            Item { Layout.fillWidth: true }

            // Neural Voice selector pill
            MouseArea {
                implicitWidth: vRow.implicitWidth + 14
                implicitHeight: 26
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    let idx = root.voicePresets.findIndex(v => v.id === VoiceState.ttsVoice)
                    const next = root.voicePresets[(idx + 1) % root.voicePresets.length]
                    VoiceState.ttsVoice = next.id
                    VoiceState.saveSettings()
                }
                Rectangle {
                    anchors.fill: parent
                    radius: VoiceStyle.pillRadius(height)
                    color: VoiceStyle.surface
                    border.width: 1
                    border.color: VoiceStyle.hairline
                }
                RowLayout {
                    id: vRow
                    anchors.centerIn: parent
                    spacing: 4
                    MaterialSymbol { visible: !VoiceStyle.isAnsi; text: "record_voice_over"; iconSize: 13; color: VoiceStyle.accent }
                    Text {
                        text: VoiceStyle.say(root.currentVoiceLabel)
                        textFormat: Text.PlainText
                        color: VoiceStyle.text
                        font.family: VoiceStyle.fontMono
                        font.pixelSize: VoiceStyle.typeCaption
                        font.weight: Font.DemiBold
                        renderType: Text.NativeRendering
                    }
                }
            }

            // Speed selector pill
            MouseArea {
                implicitWidth: spdRow.implicitWidth + 14
                implicitHeight: 26
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    const speeds = [0.85, 1.0, 1.15, 1.3, 1.5]
                    let idx = speeds.findIndex(v => Math.abs(v - VoiceState.ttsSpeed) < 0.05)
                    VoiceState.ttsSpeed = speeds[(idx + 1) % speeds.length]
                    VoiceState.saveSettings()
                }
                Rectangle {
                    anchors.fill: parent
                    radius: VoiceStyle.pillRadius(height)
                    color: VoiceStyle.surface
                    border.width: 1
                    border.color: VoiceStyle.hairline
                }
                RowLayout {
                    id: spdRow
                    anchors.centerIn: parent
                    spacing: 4
                    MaterialSymbol { visible: !VoiceStyle.isAnsi; text: "speed"; iconSize: 13; color: VoiceStyle.subtext }
                    Text {
                        text: `${VoiceState.ttsSpeed.toFixed(2)}x`
                        textFormat: Text.PlainText
                        color: VoiceStyle.text
                        font.family: VoiceStyle.fontMono
                        font.pixelSize: VoiceStyle.typeCaption
                        font.weight: Font.Bold
                        renderType: Text.NativeRendering
                    }
                }
            }
        }
    }

    // Primary Speak / Stop button (VoiceButton!)
    VoiceButton {
        Layout.fillWidth: true
        implicitHeight: Math.round(38 * VoiceStyle.density)
        emphasized: true
        destructive: VoiceState.phase === "speaking"
        enabled: VoiceState.speakDraft.trim().length > 0 || VoiceState.phase === "speaking"
        glyph: VoiceState.phase === "speaking" ? "stop" : "volume_up"
        text: VoiceState.phase === "speaking" ? VoiceState.tr("action.stop") : VoiceState.tr("action.speak")
        onClicked: VoiceState.phase === "speaking"
            ? VoiceState.stopSpeaking()
            : VoiceState.speakText(VoiceState.speakDraft)
    }
}
