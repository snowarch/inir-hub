pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import "../state"
import "../components"

ColumnLayout {
    id: root
    spacing: 12

    readonly property bool isDictating: VoiceState.recording && VoiceState.captureIntent === "dictate"
    readonly property bool voiceLit: root.isDictating && (VoiceState.voiceActive || VoiceState.voiceHeard)

    // Friendly 1-click onboarding callout when no STT backend is configured yet
    Rectangle {
        visible: !VoiceState.sttReady
        Layout.fillWidth: true
        implicitHeight: setupRow.implicitHeight + 18
        radius: VoiceStyle.radiusCard
        color: VoiceStyle.tintFill(VoiceStyle.warning)
        border.width: 1
        border.color: Qt.alpha(VoiceStyle.warning, 0.55)

        RowLayout {
            id: setupRow
            anchors.fill: parent
            anchors.margins: 10
            spacing: 10

            MaterialSymbol {
                visible: !VoiceStyle.isAnsi
                text: "info"
                iconSize: 18
                color: VoiceStyle.warning
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    Layout.fillWidth: true
                    text: VoiceStyle.say(VoiceState.tr("setup.title"))
                    textFormat: Text.PlainText
                    color: VoiceStyle.text
                    font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                    font.pixelSize: VoiceStyle.typeMeta
                    font.weight: Font.Bold
                    renderType: Text.NativeRendering
                }
                Text {
                    Layout.fillWidth: true
                    text: VoiceStyle.say(VoiceState.tr("setup.hint"))
                    textFormat: Text.PlainText
                    color: VoiceStyle.subtext
                    font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                    font.pixelSize: VoiceStyle.typeCaption
                    wrapMode: Text.WordWrap
                    renderType: Text.NativeRendering
                }
            }

            MouseArea {
                implicitWidth: cfgBtnLbl.implicitWidth + 16
                implicitHeight: 28
                cursorShape: Qt.PointingHandCursor
                onClicked: VoiceState.activeTab = "settings"
                Rectangle {
                    anchors.fill: parent
                    radius: VoiceStyle.radiusButton
                    color: VoiceStyle.accent
                }
                Text {
                    id: cfgBtnLbl
                    anchors.centerIn: parent
                    text: VoiceStyle.say(VoiceState.tr("action.openSettings"))
                    textFormat: Text.PlainText
                    color: VoiceStyle.inkOnAccent
                    font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                    font.pixelSize: VoiceStyle.typeCaption
                    font.weight: Font.Bold
                    renderType: Text.NativeRendering
                }
            }
        }
    }

    // Hero Dictation Card: clear mic proof, waveform, primary button & quick controls
    VoicePlate {
        Layout.fillWidth: true
        implicitHeight: stageCol.implicitHeight + 28
        radius: VoiceStyle.radiusCard
        color: VoiceStyle.fill
        lit: root.isDictating

        ColumnLayout {
            id: stageCol
            anchors.fill: parent
            anchors.margins: 14
            spacing: 12

            // Top row: Live voice-detection badge + hotkey chip + language chip
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    implicitWidth: stateRow.implicitWidth + 14
                    implicitHeight: 24
                    radius: VoiceStyle.pillRadius(height)
                    color: root.isDictating
                        ? VoiceStyle.tintFill(root.voiceLit ? VoiceStyle.success : VoiceStyle.accent)
                        : VoiceStyle.surface
                    border.width: 1
                    border.color: root.isDictating
                        ? (root.voiceLit ? VoiceStyle.success : VoiceStyle.accent)
                        : VoiceStyle.hairline

                    RowLayout {
                        id: stateRow
                        anchors.centerIn: parent
                        spacing: 6
                        Rectangle {
                            width: 7; height: 7; radius: VoiceStyle.isAnsi ? 0 : 4
                            color: root.isDictating
                                ? (root.voiceLit ? VoiceStyle.success : VoiceStyle.accent)
                                : (VoiceState.sttReady ? VoiceStyle.success : VoiceStyle.muted)
                        }
                        Text {
                            text: {
                                if (root.isDictating) {
                                    const label = root.voiceLit ? VoiceState.tr("status.voiceDetected") : VoiceState.tr("status.micQuiet")
                                    return VoiceStyle.say(`${label} · ${VoiceState.fmtDuration(VoiceState.recordSec)}`)
                                }
                                if (VoiceState.phase === "transcribing") return VoiceStyle.say(VoiceState.tr("status.transcribing"))
                                return VoiceStyle.say(VoiceState.resolvedSttLabel)
                            }
                            textFormat: Text.PlainText
                            color: root.isDictating
                                ? (root.voiceLit ? VoiceStyle.success : VoiceStyle.accent)
                                : VoiceStyle.text
                            font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                            font.pixelSize: VoiceStyle.typeCaption
                            font.weight: Font.DemiBold
                            renderType: Text.NativeRendering
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                // Shortcut hint badge
                Rectangle {
                    implicitWidth: hkLbl.implicitWidth + 12
                    implicitHeight: 24
                    radius: VoiceStyle.pillRadius(height)
                    color: VoiceStyle.surface
                    border.width: 1
                    border.color: VoiceStyle.hairline
                    Text {
                        id: hkLbl
                        anchors.centerIn: parent
                        text: VoiceStyle.say("Mod+Shift+D")
                        textFormat: Text.PlainText
                        color: VoiceStyle.subtext
                        font.family: VoiceStyle.fontMono
                        font.pixelSize: VoiceStyle.typeCaption
                        renderType: Text.NativeRendering
                    }
                }

        // Quick Auto-Stop VAD toggle pill right inside Dictate
        MouseArea {
            id: vadPill
            implicitWidth: vadLbl.implicitWidth + 14
            implicitHeight: 24
            cursorShape: Qt.PointingHandCursor
            onClicked: { VoiceState.autoStopSilence = !VoiceState.autoStopSilence; VoiceState.saveSettings() }
            Rectangle {
                anchors.fill: parent
                radius: VoiceStyle.pillRadius(height)
                color: VoiceState.autoStopSilence ? VoiceStyle.tintFill(VoiceStyle.accent) : VoiceStyle.surface
                border.width: 1
                border.color: VoiceState.autoStopSilence ? VoiceStyle.accent : VoiceStyle.hairline
            }
            Text {
                id: vadLbl
                anchors.centerIn: parent
                text: VoiceStyle.say(VoiceState.autoStopSilence ? "VAD ✓" : "VAD")
                textFormat: Text.PlainText
                color: VoiceState.autoStopSilence ? VoiceStyle.accent : VoiceStyle.subtext
                font.family: VoiceStyle.fontMono
                font.pixelSize: VoiceStyle.typeCaption
                font.weight: VoiceState.autoStopSilence ? Font.Bold : Font.Normal
                renderType: Text.NativeRendering
            }
        }

        // Quick language cycle pill
                MouseArea {
                    implicitWidth: langLbl.implicitWidth + 14
                    implicitHeight: 24
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const langs = ["auto", "es", "en", "fr", "de", "pt", "ja"]
                        const i = langs.indexOf(VoiceState.sttLanguage)
                        VoiceState.sttLanguage = langs[(i + 1) % langs.length]
                        VoiceState.saveSettings()
                    }
                    Rectangle {
                        anchors.fill: parent
                        radius: VoiceStyle.pillRadius(height)
                        color: VoiceStyle.surface
                        border.width: 1
                        border.color: VoiceStyle.hairline
                    }
                    Text {
                        id: langLbl
                        anchors.centerIn: parent
                        text: VoiceStyle.say(VoiceState.sttLanguage.toUpperCase())
                        textFormat: Text.PlainText
                        color: VoiceStyle.accent
                        font.family: VoiceStyle.fontMono
                        font.pixelSize: VoiceStyle.typeCaption
                        font.weight: Font.Bold
                        renderType: Text.NativeRendering
                    }
                }
            }

            // Live 5-family waveform + subtle VU level bar underneath
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6

                VoiceWaveform {
                    Layout.fillWidth: true
                    implicitHeight: 54
                    bars: VoiceState.liveBars
                    active: root.isDictating
                    tint: root.voiceLit ? VoiceStyle.success : VoiceStyle.accent
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 4
                    radius: VoiceStyle.isAnsi ? 0 : 2
                    color: VoiceStyle.surface
                    clip: true
                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: root.isDictating
                            ? Math.max(4, Math.round(parent.width * Math.min(1.0, VoiceState.liveRms * 1.45)))
                            : 0
                        radius: parent.radius
                        color: root.voiceLit ? VoiceStyle.success : VoiceStyle.accent
                        Behavior on width { enabled: VoiceStyle.motionEnabled; NumberAnimation { duration: 60 } }
                    }
                }
            }

            // Action buttons row (VoiceButton — exact sibling of PrintButton/CalButton!)
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                VoiceButton {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(38 * VoiceStyle.density)
                    emphasized: true
                    destructive: root.isDictating
                    glyph: root.isDictating ? "check" : "mic"
                    text: root.isDictating ? VoiceState.tr("action.stop") : VoiceState.tr("action.dictate")
                    onClicked: VoiceState.startCapture("dictate", false)
                }

                VoiceButton {
                    visible: root.isDictating
                    implicitHeight: Math.round(38 * VoiceStyle.density)
                    text: VoiceState.tr("action.cancel")
                    onClicked: VoiceState.cancelCapture()
                }
            }

            // Clean Output Mode selector
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                StyledText {
                    text: VoiceStyle.say(VoiceState.tr("dictate.outputMode"))
                    color: VoiceStyle.subtext
                    font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                    font.pixelSize: VoiceStyle.typeCaption
                    font.weight: VoiceStyle.weight(Font.DemiBold)
                }

                Repeater {
                    model: [
                        { id: "type", key: "dictate.mode.type" },
                        { id: "copy", key: "dictate.mode.copy" },
                        { id: "both", key: "dictate.mode.both" }
                    ]
                    delegate: VoiceButton {
                        id: modeBtn
                        required property var modelData
                        Layout.fillWidth: true
                        compact: true
                        text: VoiceState.tr(modeBtn.modelData.key)
                        selected: VoiceState.outputMode === modeBtn.modelData.id
                        onClicked: {
                            VoiceState.outputMode = modeBtn.modelData.id
                            VoiceState.saveSettings()
                        }
                    }
                }
            }
        }
    }

    // Recent Dictations section header
    RowLayout {
        Layout.fillWidth: true
        Text {
            Layout.fillWidth: true
            text: VoiceStyle.say(VoiceState.tr("dictate.recent"))
            textFormat: Text.PlainText
            color: VoiceStyle.subtext
            font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
            font.pixelSize: VoiceStyle.typeMeta
            font.weight: Font.Bold
            renderType: Text.NativeRendering
        }
        Text {
            visible: VoiceState.recentDictations.length > 0
            text: `${VoiceState.recentDictations.length}`
            textFormat: Text.PlainText
            color: VoiceStyle.muted
            font.family: VoiceStyle.fontMono
            font.pixelSize: VoiceStyle.typeCaption
            renderType: Text.NativeRendering
        }
        MouseArea {
            visible: VoiceState.recentDictations.length > 0
            implicitWidth: clrHistLbl.implicitWidth + 12
            implicitHeight: 22
            cursorShape: Qt.PointingHandCursor
            onClicked: VoiceState.clearDictations()
            Rectangle { anchors.fill: parent; radius: VoiceStyle.radiusButton; color: VoiceStyle.fill; border.width: 1; border.color: VoiceStyle.hairline }
            Text { id: clrHistLbl; anchors.centerIn: parent; text: VoiceStyle.say(VoiceState.tr("action.clear")); textFormat: Text.PlainText; color: VoiceStyle.subtext; font.pixelSize: VoiceStyle.typeCaption; renderType: Text.NativeRendering }
        }
    }

    // History list
    ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 6
        model: VoiceState.recentDictations

        Rectangle {
            visible: VoiceState.recentDictations.length === 0
            anchors.fill: parent
            radius: VoiceStyle.radiusCard
            color: Qt.alpha(VoiceStyle.fill, 0.55)
            border.width: 1
            border.color: Qt.alpha(VoiceStyle.hairline, 0.65)

            ColumnLayout {
                anchors.centerIn: parent
                width: parent.width - 36
                spacing: 6
                MaterialSymbol {
                    visible: !VoiceStyle.isAnsi
                    Layout.alignment: Qt.AlignHCenter
                    text: "keyboard_voice"
                    iconSize: 26
                    color: VoiceStyle.muted
                }
                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: VoiceStyle.say(VoiceState.tr("dictate.empty"))
                    textFormat: Text.PlainText
                    color: VoiceStyle.muted
                    font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                    font.pixelSize: VoiceStyle.typeMeta
                    renderType: Text.NativeRendering
                }
            }
        }

        delegate: VoicePlate {
            id: histCard
            required property var modelData
            required property int index
            readonly property int wordCount: {
                const t = String(modelData?.text || "").trim()
                return t ? t.split(/\s+/).length : 0
            }
            width: ListView.view.width
            implicitHeight: itemRow.implicitHeight + 16
            radius: VoiceStyle.radiusCard
            color: VoiceStyle.fill

            RowLayout {
                id: itemRow
                anchors.fill: parent
                anchors.margins: 9
                spacing: 8

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        Layout.fillWidth: true
                        text: histCard.modelData.text
                        textFormat: Text.PlainText
                        color: VoiceStyle.text
                        font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                        font.pixelSize: VoiceStyle.typeLabel
                        wrapMode: Text.WordWrap
                        maximumLineCount: 3
                        elide: Text.ElideRight
                        renderType: Text.NativeRendering
                    }
                    Text {
                        text: `${histCard.modelData.time || ""}  ·  ${VoiceState.tr("dictate.words", { n: histCard.wordCount })}`
                        textFormat: Text.PlainText
                        color: VoiceStyle.muted
                        font.family: VoiceStyle.fontMono
                        font.pixelSize: VoiceStyle.typeCaption
                        renderType: Text.NativeRendering
                    }
                }

                VoiceButton {
                    compact: true
                    text: VoiceState.tr("action.type")
                    onClicked: VoiceState.injectText(histCard.modelData.text, "type")
                }

                VoiceButton {
                    compact: true
                    text: VoiceState.tr("action.copy")
                    onClicked: VoiceState.injectText(histCard.modelData.text, "copy")
                }

                VoiceButton {
                    compact: true
                    selected: true
                    text: VoiceState.tr("action.speak")
                    onClicked: VoiceState.speakText(histCard.modelData.text)
                }
            }
        }
    }
}
