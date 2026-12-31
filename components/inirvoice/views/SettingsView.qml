pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import "../state"
import "../components"

// Flagship 4-Tab iNiR Settings Studio — 1:1 visual sibling of iNiRPrint / iNiRCalendar / iNiRConnect
// using VoicePlate (IrisPlate), VoiceButton (RippleButton / ANSi [brackets] / NiHiL pills),
// and VoiceSettingRow (elastic VoiceSwitch / ANSi [x] [ ]).
ColumnLayout {
    id: root
    spacing: Math.round(10 * VoiceStyle.density)

    property string subTab: "general" // general | stt | models | system
    property bool showKeys: false

    readonly property int installedModelsCount: (VoiceState.probeInfo.localModels || []).length
    readonly property real installedModelsMb: {
        const list = VoiceState.probeInfo.localModels || []
        let sum = 0
        for (let i = 0; i < list.length; i++) sum += Number(list[i].sizeMb || 0)
        return sum
    }

    function fmtSpeed(kbs: int): string {
        if (kbs <= 0) return ""
        if (kbs >= 1024) return `${(kbs / 1024).toFixed(1)} MB/s`
        return `${kbs} KB/s`
    }

    component SectionCard: VoicePlate {
        id: sc
        property string title: ""
        property string icon: ""
        property string badge: ""
        default property alias bodyData: innerCol.data
        Layout.fillWidth: true
        implicitHeight: innerCol.implicitHeight + Math.round(22 * VoiceStyle.density)
        radius: VoiceStyle.radiusCard
        color: VoiceStyle.fill

        ColumnLayout {
            id: innerCol
            anchors.fill: parent
            anchors.margins: Math.round(11 * VoiceStyle.density)
            spacing: Math.round(8 * VoiceStyle.density)

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * VoiceStyle.density)
                MaterialSymbol {
                    visible: !VoiceStyle.isAnsi && sc.icon.length > 0
                    text: sc.icon
                    iconSize: Math.round(16 * VoiceStyle.density)
                    color: VoiceStyle.accent
                }
                StyledText {
                    Layout.fillWidth: true
                    text: VoiceStyle.say(sc.title)
                    color: VoiceStyle.text
                    font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                    font.pixelSize: VoiceStyle.typeMeta
                    font.weight: VoiceStyle.weight(Font.Bold)
                }
                Rectangle {
                    visible: sc.badge.length > 0
                    implicitWidth: scBadgeLbl.implicitWidth + 10
                    implicitHeight: 19
                    radius: VoiceStyle.pillRadius(height)
                    color: VoiceStyle.formPlate
                    border.width: VoiceStyle.isIris ? 0 : 1
                    border.color: VoiceStyle.plateEdge
                    Text {
                        id: scBadgeLbl
                        anchors.centerIn: parent
                        text: VoiceStyle.say(sc.badge)
                        textFormat: Text.PlainText
                        color: VoiceStyle.accent
                        font.family: VoiceStyle.fontMono
                        font.pixelSize: VoiceStyle.typeMicro
                        font.weight: Font.Bold
                        renderType: Text.NativeRendering
                    }
                }
            }
        }
    }

    // ── Top Segmented Sub-Tab Bar (VoiceButton!) ──
    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(6 * VoiceStyle.density)

        Repeater {
            model: [
                { id: "general", icon: "tune",     key: "settings.tab.general" },
                { id: "stt",     icon: "mic",      key: "settings.tab.stt" },
                { id: "models",  icon: "download", key: "settings.tab.models" },
                { id: "system",  icon: "verified", key: "settings.tab.system" }
            ]
            delegate: VoiceButton {
                id: tabBtn
                required property var modelData
                Layout.fillWidth: true
                compact: true
                glyph: tabBtn.modelData.icon
                text: VoiceState.tr(tabBtn.modelData.key)
                selected: root.subTab === tabBtn.modelData.id
                onClicked: root.subTab = tabBtn.modelData.id
            }
        }
    }

    // ── Scrollable Active Settings Page ──
    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentWidth: width
        contentHeight: activeCol.implicitHeight + 12
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: activeCol
            width: parent.width
            spacing: Math.round(10 * VoiceStyle.density)

            // ═══════════════════════════════════════════
            // TAB 1: GENERAL (Hotkeys, Switches, Layout)
            // ═══════════════════════════════════════════
            ColumnLayout {
                visible: root.subTab === "general"
                Layout.fillWidth: true
                spacing: Math.round(10 * VoiceStyle.density)

                SectionCard {
                    title: VoiceState.tr("settings.hotkeys")
                    icon: "keyboard"

                    Flow {
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: [
                                { key: "Mod+Shift+D", desc: VoiceState.tr("tab.dictate") },
                                { key: "Mod+Alt+V",   desc: VoiceState.tr("title") },
                                { key: "Mod+Alt+D",   desc: VoiceState.tr("tab.commands") }
                            ]
                            delegate: VoicePlate {
                                id: hkItem
                                required property var modelData
                                implicitWidth: hkRow.implicitWidth + 14
                                implicitHeight: 26
                                radius: VoiceStyle.radiusRow
                                color: VoiceStyle.formPlate
                                RowLayout {
                                    id: hkRow
                                    anchors.centerIn: parent
                                    spacing: 6
                                    Text { text: hkItem.modelData.key; color: VoiceStyle.accent; font.family: VoiceStyle.fontMono; font.pixelSize: VoiceStyle.typeCaption; font.weight: Font.Bold }
                                    Text { text: VoiceStyle.say(hkItem.modelData.desc); color: VoiceStyle.subtext; font.pixelSize: VoiceStyle.typeCaption }
                                }
                            }
                        }
                    }

                    VoiceButton {
                        compact: true
                        glyph: "bolt"
                        text: VoiceState.tr("settings.installHotkeys")
                        onClicked: VoiceState.installNiriHotkeys()
                    }
                }

                SectionCard {
                    title: VoiceState.tr("settings.behavior")
                    icon: "toggle_on"

                    VoiceSettingRow {
                        glyph: "graphic_eq"
                        title: VoiceState.tr("settings.autoStop")
                        subtitle: VoiceState.tr("settings.autoStopHint")
                        checked: VoiceState.autoStopSilence
                        onToggled: { VoiceState.autoStopSilence = !VoiceState.autoStopSilence; VoiceState.saveSettings() }
                    }

                    VoiceSettingRow {
                        glyph: "subtitles"
                        title: VoiceState.tr("settings.autoHud")
                        subtitle: VoiceState.tr("settings.autoHudHint")
                        checked: VoiceState.autoHud
                        onToggled: { VoiceState.autoHud = !VoiceState.autoHud; VoiceState.saveSettings() }
                    }

                    VoiceSettingRow {
                        glyph: "dock_to_bottom"
                        title: VoiceState.tr("settings.barIndicator")
                        checked: VoiceState.barIndicatorEnabled
                        onToggled: { VoiceState.barIndicatorEnabled = !VoiceState.barIndicatorEnabled; VoiceState.saveSettings() }
                    }

                    RowLayout {
                        visible: VoiceState.barIndicatorEnabled
                        Layout.fillWidth: true
                        spacing: 6
                        StyledText { text: VoiceStyle.say(VoiceState.tr("settings.barPos")); color: VoiceStyle.subtext; font.pixelSize: VoiceStyle.typeCaption }
                        Repeater {
                            model: ["top-left", "top-center", "top-right"]
                            delegate: VoiceButton {
                                id: bpBtn
                                required property string modelData
                                compact: true
                                text: bpBtn.modelData
                                selected: VoiceState.barIndicatorPosition === bpBtn.modelData
                                onClicked: { VoiceState.barIndicatorPosition = bpBtn.modelData; VoiceState.saveSettings() }
                            }
                        }
                    }

                    VoiceSettingRow {
                        glyph: "auto_awesome"
                        title: VoiceState.tr("memos.autoTranscribe")
                        checked: VoiceState.memoAutoTranscribe
                        onToggled: { VoiceState.memoAutoTranscribe = !VoiceState.memoAutoTranscribe; VoiceState.saveSettings() }
                    }
                }

                SectionCard {
                    title: VoiceState.tr("settings.layout")
                    icon: "dashboard"

                    Flow {
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: ["auto", "center", "top", "bottom", "top-left", "top-right", "bottom-left", "bottom-right"]
                            delegate: VoiceButton {
                                id: posBtn
                                required property string modelData
                                compact: true
                                text: VoiceState.tr("pos." + posBtn.modelData)
                                selected: VoiceState.panelPosition === posBtn.modelData
                                onClicked: { VoiceState.panelPosition = posBtn.modelData; VoiceState.saveSettings() }
                            }
                        }
                    }
                }
            }

            // ═══════════════════════════════════════════
            // TAB 2: AUDIO & STT (Mic, Provider, Lang, Keys)
            // ═══════════════════════════════════════════
            ColumnLayout {
                visible: root.subTab === "stt"
                Layout.fillWidth: true
                spacing: Math.round(10 * VoiceStyle.density)

                SectionCard {
                    title: VoiceState.tr("settings.microphone")
                    icon: "settings_voice"
                    badge: `${(VoiceState.probeInfo.micSources || []).length}`

                    Flow {
                        Layout.fillWidth: true
                        spacing: 6

                        VoiceButton {
                            compact: true
                            text: VoiceState.tr("settings.micAuto")
                            selected: VoiceState.micSource === "auto"
                            onClicked: { VoiceState.micSource = "auto"; VoiceState.saveSettings() }
                        }

                        Repeater {
                            model: VoiceState.probeInfo.micSources || []
                            delegate: VoiceButton {
                                id: micBtn
                                required property var modelData
                                compact: true
                                Layout.maximumWidth: 260
                                text: String(micBtn.modelData.label || micBtn.modelData.name)
                                selected: VoiceState.micSource === micBtn.modelData.name
                                onClicked: { VoiceState.micSource = micBtn.modelData.name; VoiceState.saveSettings() }
                            }
                        }
                    }
                }

                SectionCard {
                    title: VoiceState.tr("settings.stt")
                    icon: "mic"
                    badge: VoiceState.resolvedSttLabel

                    Flow {
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: ["auto", "local", "groq", "gemini", "openai"]
                            delegate: VoiceButton {
                                id: provBtn
                                required property string modelData
                                compact: true
                                text: provBtn.modelData.toUpperCase()
                                selected: VoiceState.sttProvider === provBtn.modelData
                                onClicked: { VoiceState.sttProvider = provBtn.modelData; VoiceState.saveSettings() }
                            }
                        }
                    }

                    StyledText { text: VoiceStyle.say(VoiceState.tr("settings.language")); color: VoiceStyle.subtext; font.pixelSize: VoiceStyle.typeCaption; font.weight: VoiceStyle.weight(Font.DemiBold) }

                    Flow {
                        Layout.fillWidth: true
                        spacing: 5
                        Repeater {
                            model: ["auto", "es", "en", "fr", "de", "pt", "it", "ja", "ko", "zh"]
                            delegate: VoiceButton {
                                id: lgBtn
                                required property string modelData
                                compact: true
                                text: lgBtn.modelData.toUpperCase()
                                selected: VoiceState.sttLanguage === lgBtn.modelData
                                onClicked: { VoiceState.sttLanguage = lgBtn.modelData; VoiceState.saveSettings() }
                            }
                        }
                    }
                }

                SectionCard {
                    title: VoiceState.tr("settings.apiKey")
                    icon: "key"

                    RowLayout {
                        Layout.fillWidth: true
                        StyledText {
                            Layout.fillWidth: true
                            text: VoiceStyle.say(VoiceState.tr("settings.keyringHint"))
                            color: VoiceStyle.muted; font.pixelSize: VoiceStyle.typeCaption; wrapMode: Text.WordWrap
                        }
                        VoiceButton {
                            compact: true
                            quiet: true
                            text: root.showKeys ? VoiceState.tr("settings.hide") : VoiceState.tr("settings.show")
                            onClicked: root.showKeys = !root.showKeys
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2; columnSpacing: 8; rowSpacing: 6

                        StyledText { text: VoiceState.effGroqKey ? "Groq ✓" : "Groq Key"; color: VoiceState.effGroqKey ? VoiceStyle.success : VoiceStyle.subtext; font.pixelSize: VoiceStyle.typeCaption; font.weight: VoiceState.effGroqKey ? Font.Bold : Font.Normal }
                        Rectangle {
                            Layout.fillWidth: true; implicitHeight: 30; radius: VoiceStyle.radiusButton
                            color: VoiceStyle.formPlate; border.width: 1; border.color: groqIn.activeFocus ? VoiceStyle.accent : VoiceStyle.plateEdge
                            TextInput {
                                id: groqIn; anchors.fill: parent; anchors.margins: 6; verticalAlignment: TextInput.AlignVCenter
                                echoMode: root.showKeys ? TextInput.Normal : TextInput.Password; color: VoiceStyle.text; font.pixelSize: VoiceStyle.typeCaption; clip: true
                                text: VoiceState.customGroqKey
                                onEditingFinished: { VoiceState.customGroqKey = text; VoiceState.saveSettings() }
                            }
                        }

                        StyledText { text: VoiceState.effGeminiKey ? "Gemini ✓" : "Gemini Key"; color: VoiceState.effGeminiKey ? VoiceStyle.success : VoiceStyle.subtext; font.pixelSize: VoiceStyle.typeCaption; font.weight: VoiceState.effGeminiKey ? Font.Bold : Font.Normal }
                        Rectangle {
                            Layout.fillWidth: true; implicitHeight: 30; radius: VoiceStyle.radiusButton
                            color: VoiceStyle.formPlate; border.width: 1; border.color: gemIn.activeFocus ? VoiceStyle.accent : VoiceStyle.plateEdge
                            TextInput {
                                id: gemIn; anchors.fill: parent; anchors.margins: 6; verticalAlignment: TextInput.AlignVCenter
                                echoMode: root.showKeys ? TextInput.Normal : TextInput.Password; color: VoiceStyle.text; font.pixelSize: VoiceStyle.typeCaption; clip: true
                                text: VoiceState.customGeminiKey
                                onEditingFinished: { VoiceState.customGeminiKey = text; VoiceState.saveSettings() }
                            }
                        }

                        StyledText { text: VoiceState.effOpenaiKey ? "OpenAI ✓" : "OpenAI Key"; color: VoiceState.effOpenaiKey ? VoiceStyle.success : VoiceStyle.subtext; font.pixelSize: VoiceStyle.typeCaption; font.weight: VoiceState.effOpenaiKey ? Font.Bold : Font.Normal }
                        Rectangle {
                            Layout.fillWidth: true; implicitHeight: 30; radius: VoiceStyle.radiusButton
                            color: VoiceStyle.formPlate; border.width: 1; border.color: oaiIn.activeFocus ? VoiceStyle.accent : VoiceStyle.plateEdge
                            TextInput {
                                id: oaiIn; anchors.fill: parent; anchors.margins: 6; verticalAlignment: TextInput.AlignVCenter
                                echoMode: root.showKeys ? TextInput.Normal : TextInput.Password; color: VoiceStyle.text; font.pixelSize: VoiceStyle.typeCaption; clip: true
                                text: VoiceState.customOpenaiKey
                                onEditingFinished: { VoiceState.customOpenaiKey = text; VoiceState.saveSettings() }
                            }
                        }
                    }
                }
            }

            // TAB 3: OFFLINE WHISPER MODEL MANAGER (delegated component)
            SettingsModelsTab {
                visible: root.subTab === "models"
                Layout.fillWidth: true
            }

            // ═══════════════════════════════════════════
            // TAB 4: SYSTEM (TTS Defaults & Diagnostics)
            // ═══════════════════════════════════════════
            ColumnLayout {
                visible: root.subTab === "system"
                Layout.fillWidth: true
                spacing: Math.round(10 * VoiceStyle.density)

                SectionCard {
                    title: VoiceState.tr("settings.tts")
                    icon: "volume_up"

                    Flow {
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: ["auto", "piper", "edge", "espeak"]
                            delegate: VoiceButton {
                                id: ttsBtn
                                required property string modelData
                                compact: true
                                text: ttsBtn.modelData.toUpperCase()
                                selected: VoiceState.ttsEngine === ttsBtn.modelData
                                onClicked: { VoiceState.ttsEngine = ttsBtn.modelData; VoiceState.saveSettings() }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        StyledText { text: VoiceStyle.say(VoiceState.tr("speak.speed")); color: VoiceStyle.subtext; font.pixelSize: VoiceStyle.typeCaption }
                        Repeater {
                            model: [0.85, 1.0, 1.15, 1.3, 1.5]
                            delegate: VoiceButton {
                                id: spOpt
                                required property real modelData
                                compact: true
                                text: `${spOpt.modelData.toFixed(2)}x`
                                selected: Math.abs(VoiceState.ttsSpeed - spOpt.modelData) < 0.04
                                onClicked: { VoiceState.ttsSpeed = spOpt.modelData; VoiceState.saveSettings() }
                            }
                        }
                    }
                }

                SectionCard {
                    title: VoiceState.tr("settings.diagnostics")
                    icon: "verified"

                    Flow {
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: {
                                const p = VoiceState.probeInfo
                                return [
                                    { ok: (p.recorders || []).length > 0, txt: `Mic (${(p.recorders || [])[0] || "none"})` },
                                    { ok: (p.typers || []).length > 0,    txt: `Type (${(p.typers || [])[0] || "none"})` },
                                    { ok: Boolean(p.hasClipboard),        txt: "Clipboard" },
                                    { ok: Boolean(p.localSttReady),       txt: `Whisper (${VoiceState.effectiveLocalModel || "none"})` },
                                    { ok: (p.ttsEngines || []).length > 0, txt: `TTS (${(p.ttsEngines || []).join("/") || "none"})` },
                                    { ok: Boolean(p.hasFfmpeg),           txt: "FFmpeg" },
                                    { ok: Boolean(p.hasMpv),              txt: "MPV BG Media" }
                                ]
                            }
                            delegate: Rectangle {
                                id: dBadge
                                required property var modelData
                                implicitWidth: dbLbl.implicitWidth + 14; implicitHeight: 24
                                radius: VoiceStyle.pillRadius(height)
                                color: dBadge.modelData.ok ? VoiceStyle.tintFill(VoiceStyle.success) : VoiceStyle.formPlate
                                border.width: VoiceStyle.isIris ? 0 : 1
                                border.color: dBadge.modelData.ok ? Qt.alpha(VoiceStyle.success, 0.5) : VoiceStyle.plateEdge
                                Text {
                                    id: dbLbl; anchors.centerIn: parent
                                    text: VoiceStyle.say(`${dBadge.modelData.ok ? "✓" : "○"} ${dBadge.modelData.txt}`)
                                    color: dBadge.modelData.ok ? VoiceStyle.success : VoiceStyle.muted
                                    font.family: VoiceStyle.fontMono; font.pixelSize: VoiceStyle.typeCaption
                                }
                            }
                        }
                    }

                    VoiceButton {
                        compact: true
                        glyph: "refresh"
                        text: VoiceState.tr("settings.reprobe")
                        onClicked: { VoiceState.refreshAll(); VoiceState.refreshApps() }
                    }
                }
            }
        }
    }
}
