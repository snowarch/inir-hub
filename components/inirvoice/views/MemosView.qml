pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import "../state"
import "../components"

// Flagship Voice Memos Studio:
// Live recorder + auto-transcribe + speed/format controls, search + filter + storage telemetry,
// interactive seekable waveform scrubber on every memo, star/pin, category tags, expandable
// transcripts with TTS/copy/type, inline rename, and 2-click safe delete!
ColumnLayout {
    id: root
    spacing: 10

    readonly property bool isRecMemo: VoiceState.recording && VoiceState.captureIntent === "memo"
    readonly property bool voiceLit: root.isRecMemo && (VoiceState.voiceActive || VoiceState.voiceHeard)

    function tagColor(tag: string): color {
        if (tag === "idea") return VoiceStyle.warning
        if (tag === "meeting") return VoiceStyle.accent
        if (tag === "todo") return VoiceStyle.success
        return VoiceStyle.subtext
    }

    // ── 1. Recorder & Studio Options Plate ──
    VoicePlate {
        Layout.fillWidth: true
        implicitHeight: recCol.implicitHeight + 22
        radius: VoiceStyle.radiusCard
        color: VoiceStyle.fill
        lit: root.isRecMemo

        ColumnLayout {
            id: recCol
            anchors.fill: parent
            anchors.margins: 11
            spacing: 9

            VoiceWaveform {
                Layout.fillWidth: true
                implicitHeight: 42
                bars: VoiceState.liveBars
                active: root.isRecMemo
                tint: root.voiceLit ? VoiceStyle.success : (root.isRecMemo ? VoiceStyle.danger : VoiceStyle.accent)
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 7

                VoiceButton {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(36 * VoiceStyle.density)
                    emphasized: true
                    destructive: root.isRecMemo
                    glyph: root.isRecMemo ? "stop" : "fiber_manual_record"
                    text: root.isRecMemo
                        ? `${VoiceState.tr("action.stop")} · ${VoiceState.fmtDuration(VoiceState.recordSec)}`
                        : VoiceState.tr("action.recordMemo")
                    onClicked: VoiceState.startCapture("memo", false)
                }

                VoiceButton {
                    implicitHeight: Math.round(36 * VoiceStyle.density)
                    compact: true
                    selected: VoiceState.memoAutoTranscribe
                    text: `${VoiceState.memoAutoTranscribe ? "✓ " : ""}${VoiceState.tr("memos.autoTranscribe")}`
                    onClicked: { VoiceState.memoAutoTranscribe = !VoiceState.memoAutoTranscribe; VoiceState.saveSettings() }
                }

                VoiceButton {
                    implicitHeight: Math.round(36 * VoiceStyle.density)
                    compact: true
                    text: `${VoiceState.memoPlaySpeed.toFixed(VoiceState.memoPlaySpeed % 1 === 0 ? 1 : 2)}x`
                    onClicked: {
                        const spds = [1.0, 1.25, 1.5, 2.0]
                        const i = spds.findIndex(v => Math.abs(v - VoiceState.memoPlaySpeed) < 0.05)
                        VoiceState.memoPlaySpeed = spds[(i + 1) % spds.length]
                        VoiceState.saveSettings()
                    }
                }

                VoiceButton {
                    implicitHeight: Math.round(36 * VoiceStyle.density)
                    compact: true
                    text: VoiceState.memoExportFormat.toUpperCase()
                    onClicked: {
                        const fmts = ["ogg", "mp3", "wav"]
                        const i = fmts.indexOf(VoiceState.memoExportFormat)
                        VoiceState.memoExportFormat = fmts[(i + 1) % fmts.length]
                        VoiceState.saveSettings()
                    }
                }

                VoiceIconButton {
                    materialIcon: "folder_open"
                    onClicked: VoiceState.openMemoExportFolder()
                }
            }
        }
    }

    // ── 2. Search + Filter + Library Telemetry Row ──
    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        // Search input
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 30
            radius: VoiceStyle.radiusButton
            color: VoiceStyle.fill
            border.width: 1
            border.color: searchField.activeFocus ? VoiceStyle.accent : VoiceStyle.hairline

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 6
                spacing: 6
                MaterialSymbol { visible: !VoiceStyle.isAnsi; text: "search"; iconSize: 15; color: VoiceStyle.muted }
                TextInput {
                    id: searchField
                    Layout.fillWidth: true
                    verticalAlignment: TextInput.AlignVCenter
                    color: VoiceStyle.text
                    font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                    font.pixelSize: VoiceStyle.typeCaption
                    clip: true
                    text: VoiceState.memoSearch
                    onTextChanged: VoiceState.memoSearch = text
                    Text {
                        visible: !searchField.text
                        anchors.verticalCenter: parent.verticalCenter
                        text: VoiceStyle.say(VoiceState.tr("memos.search"))
                        color: VoiceStyle.muted
                        font.pixelSize: VoiceStyle.typeCaption
                    }
                }
                MouseArea {
                    visible: VoiceState.memoSearch.length > 0
                    implicitWidth: 18; implicitHeight: 18
                    cursorShape: Qt.PointingHandCursor
                    onClicked: VoiceState.memoSearch = ""
                    Text { anchors.centerIn: parent; text: "✕"; color: VoiceStyle.muted; font.pixelSize: VoiceStyle.typeMicro }
                }
            }
        }

        // Filter pills: All / Pinned / Transcribed
        Repeater {
            model: [
                { id: "all",         key: "memos.filter.all" },
                { id: "pinned",      key: "memos.filter.pinned" },
                { id: "transcribed", key: "memos.filter.transcribed" }
            ]
            delegate: VoiceButton {
                id: fltBtn
                required property var modelData
                compact: true
                text: VoiceState.tr(fltBtn.modelData.key)
                selected: VoiceState.memoFilter === fltBtn.modelData.id
                onClicked: VoiceState.memoFilter = fltBtn.modelData.id
            }
        }

        // Compact stats summary
        Text {
            visible: (VoiceState.memosStats?.count ?? 0) > 0
            text: `${VoiceState.fmtDuration(VoiceState.memosStats?.totalDuration ?? 0)} · ${(VoiceState.memosStats?.totalMb ?? 0).toFixed(1)} MB`
            textFormat: Text.PlainText
            color: VoiceStyle.muted
            font.family: VoiceStyle.fontMono
            font.pixelSize: VoiceStyle.typeCaption
            renderType: Text.NativeRendering
        }
    }

    // ── 3. Voice Memos Library List ──
    ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 8
        model: VoiceState.filteredMemos

        // Calm empty / no-match state
        VoicePlate {
            visible: VoiceState.filteredMemos.length === 0
            anchors.fill: parent
            radius: VoiceStyle.radiusCard
            color: Qt.alpha(VoiceStyle.fill, 0.55)

            ColumnLayout {
                anchors.centerIn: parent
                width: parent.width - 40
                spacing: 6
                MaterialSymbol {
                    visible: !VoiceStyle.isAnsi
                    Layout.alignment: Qt.AlignHCenter
                    text: VoiceState.memos.length === 0 ? "graphic_eq" : "search_off"
                    iconSize: 28
                    color: VoiceStyle.muted
                }
                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: VoiceStyle.say(VoiceState.memos.length === 0
                        ? VoiceState.tr("memos.empty")
                        : VoiceState.tr("memos.noMatch"))
                    textFormat: Text.PlainText
                    color: VoiceStyle.muted
                    font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                    font.pixelSize: VoiceStyle.typeMeta
                    renderType: Text.NativeRendering
                }
            }
        }

        delegate: VoicePlate {
            id: memoCard
            required property var modelData
            property bool editingTitle: false
            property bool expandedTranscript: false
            property bool confirmDel: false

            readonly property bool isPlaying: VoiceState.playingMemoId === modelData.id
            readonly property bool isTranscribing: VoiceState.transcribingMemoId === modelData.id
            readonly property bool hasTranscript: Boolean(modelData.transcript && modelData.transcript.trim().length > 0)
            readonly property real dur: Math.max(0.1, Number(modelData.duration || 0))
            readonly property real playFrac: memoCard.isPlaying ? Math.min(1, VoiceState.playPosSec / memoCard.dur) : 0

            width: ListView.view.width
            implicitHeight: memoCol.implicitHeight + 20
            radius: VoiceStyle.radiusCard
            color: VoiceStyle.fill
            lit: memoCard.isPlaying || Boolean(modelData.pinned)

            Timer {
                id: delResetTimer
                interval: 3000
                repeat: false
                onTriggered: memoCard.confirmDel = false
            }

            ColumnLayout {
                id: memoCol
                anchors.fill: parent
                anchors.margins: 10
                spacing: 8

                // Row 1: Play button + Title/Rename + Tag + Pin Star
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    MouseArea {
                        implicitWidth: 34
                        implicitHeight: 34
                        cursorShape: Qt.PointingHandCursor
                        onClicked: VoiceState.togglePlayMemo(memoCard.modelData.id, memoCard.modelData.path, memoCard.dur)
                        Rectangle {
                            anchors.fill: parent
                            radius: VoiceStyle.pillRadius(height)
                            color: memoCard.isPlaying ? VoiceStyle.accent : VoiceStyle.surface
                            border.width: 1
                            border.color: memoCard.isPlaying ? VoiceStyle.accent : VoiceStyle.hairline
                        }
                        MaterialSymbol {
                            visible: !VoiceStyle.isAnsi
                            anchors.centerIn: parent
                            text: memoCard.isPlaying ? "stop" : "play_arrow"
                            iconSize: 18
                            fill: 1
                            color: memoCard.isPlaying ? VoiceStyle.inkOnAccent : VoiceStyle.text
                        }
                        Text {
                            visible: VoiceStyle.isAnsi
                            anchors.centerIn: parent
                            text: memoCard.isPlaying ? "[]" : "|>"
                            textFormat: Text.PlainText
                            color: memoCard.isPlaying ? VoiceStyle.inkOnAccent : VoiceStyle.text
                            font.family: VoiceStyle.fontMono
                            font.pixelSize: VoiceStyle.typeCaption
                            font.weight: Font.Bold
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            visible: !memoCard.editingTitle
                            Layout.fillWidth: true
                            text: memoCard.modelData.title || memoCard.modelData.id
                            textFormat: Text.PlainText
                            color: VoiceStyle.text
                            font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                            font.pixelSize: VoiceStyle.typeLabel
                            font.weight: Font.Bold
                            elide: Text.ElideRight
                            renderType: Text.NativeRendering
                        }

                        Rectangle {
                            visible: memoCard.editingTitle
                            Layout.fillWidth: true
                            implicitHeight: 24
                            radius: VoiceStyle.radiusButton
                            color: VoiceStyle.surface
                            border.width: 1
                            border.color: VoiceStyle.accent
                            TextInput {
                                id: renameInput
                                anchors.fill: parent
                                anchors.leftMargin: 6
                                anchors.rightMargin: 6
                                verticalAlignment: TextInput.AlignVCenter
                                color: VoiceStyle.text
                                font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                                font.pixelSize: VoiceStyle.typeCaption
                                clip: true
                                text: memoCard.modelData.title || ""
                                onAccepted: {
                                    VoiceState.renameMemo(memoCard.modelData.id, text)
                                    memoCard.editingTitle = false
                                }
                                Keys.onEscapePressed: memoCard.editingTitle = false
                            }
                        }

                        Text {
                            text: {
                                const timeStr = memoCard.isPlaying
                                    ? `${VoiceState.fmtDuration(VoiceState.playPosSec)} / ${VoiceState.fmtDuration(memoCard.dur)}`
                                    : VoiceState.fmtDuration(memoCard.dur)
                                const kb = Number(memoCard.modelData.sizeKb || 0)
                                const sz = kb >= 1024 ? `${(kb / 1024).toFixed(1)} MB` : `${Math.round(kb)} KB`
                                return `${memoCard.modelData.createdAt || ""}  ·  ${timeStr}  ·  ${sz}`
                            }
                            textFormat: Text.PlainText
                            color: memoCard.isPlaying ? VoiceStyle.accent : VoiceStyle.muted
                            font.family: VoiceStyle.fontMono
                            font.pixelSize: VoiceStyle.typeCaption
                            renderType: Text.NativeRendering
                        }
                    }

                    // Clickable category tag pill (Note / Idea / Meeting / Todo)
                    MouseArea {
                        id: tagPill
                        readonly property string t: String(memoCard.modelData.tag || "note")
                        implicitWidth: tagLbl.implicitWidth + 14
                        implicitHeight: 22
                        cursorShape: Qt.PointingHandCursor
                        onClicked: VoiceState.cycleMemoTag(memoCard.modelData.id, tagPill.t)
                        Rectangle {
                            anchors.fill: parent
                            radius: VoiceStyle.pillRadius(height)
                            color: VoiceStyle.tintFill(root.tagColor(tagPill.t))
                            border.width: 1
                            border.color: Qt.alpha(root.tagColor(tagPill.t), 0.45)
                        }
                        Text {
                            id: tagLbl
                            anchors.centerIn: parent
                            text: VoiceStyle.say(VoiceState.tr("memos.tag." + tagPill.t))
                            textFormat: Text.PlainText
                            color: root.tagColor(tagPill.t)
                            font.family: VoiceStyle.fontMono
                            font.pixelSize: Math.max(9, VoiceStyle.typeCaption - 1)
                            font.weight: Font.Bold
                            renderType: Text.NativeRendering
                        }
                    }

                    // Favorite / Pin Star button
                    MouseArea {
                        id: starBtn
                        readonly property bool isPin: Boolean(memoCard.modelData.pinned)
                        implicitWidth: 26
                        implicitHeight: 26
                        cursorShape: Qt.PointingHandCursor
                        onClicked: VoiceState.togglePinMemo(memoCard.modelData.id)
                        Rectangle {
                            anchors.fill: parent
                            radius: VoiceStyle.radiusButton
                            color: starBtn.isPin ? VoiceStyle.tintFill(VoiceStyle.warning) : VoiceStyle.surface
                            border.width: 1
                            border.color: starBtn.isPin ? VoiceStyle.warning : VoiceStyle.hairline
                        }
                        MaterialSymbol {
                            visible: !VoiceStyle.isAnsi
                            anchors.centerIn: parent
                            text: "star"
                            iconSize: 15
                            fill: starBtn.isPin ? 1 : 0
                            color: starBtn.isPin ? VoiceStyle.warning : VoiceStyle.muted
                        }
                        Text {
                            visible: VoiceStyle.isAnsi
                            anchors.centerIn: parent
                            text: starBtn.isPin ? "*" : "."
                            color: starBtn.isPin ? VoiceStyle.warning : VoiceStyle.muted
                            font.family: VoiceStyle.fontMono
                            font.pixelSize: VoiceStyle.typeMeta
                        }
                    }
                }

                // Row 2: Full-width Interactive Seekable Waveform Scrubber!
                MemoWaveScrubber {
                    Layout.fillWidth: true
                    peaks: memoCard.modelData.waveform || []
                    progress: memoCard.playFrac
                    playing: memoCard.isPlaying
                    onSeekRequested: ratio => VoiceState.playMemoAt(memoCard.modelData.id, memoCard.modelData.path, memoCard.dur, ratio * memoCard.dur)
                }

                // Row 3: Transcript preview card (expandable + Speak/Copy/Type!)
                Rectangle {
                    visible: memoCard.hasTranscript
                    Layout.fillWidth: true
                    implicitHeight: trCol.implicitHeight + 14
                    radius: VoiceStyle.radiusButton
                    color: VoiceStyle.surface
                    border.width: 1
                    border.color: VoiceStyle.hairline

                    ColumnLayout {
                        id: trCol
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 4

                        Text {
                            id: trText
                            Layout.fillWidth: true
                            text: memoCard.modelData.transcript || ""
                            textFormat: Text.PlainText
                            color: VoiceStyle.text
                            font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                            font.pixelSize: VoiceStyle.typeMeta
                            wrapMode: Text.WordWrap
                            maximumLineCount: memoCard.expandedTranscript ? 40 : 3
                            elide: Text.ElideRight
                            renderType: Text.NativeRendering
                        }

                        MouseArea {
                            visible: trText.truncated || memoCard.expandedTranscript
                            implicitWidth: expLbl.implicitWidth
                            implicitHeight: 16
                            cursorShape: Qt.PointingHandCursor
                            onClicked: memoCard.expandedTranscript = !memoCard.expandedTranscript
                            Text {
                                id: expLbl
                                text: VoiceStyle.say(memoCard.expandedTranscript ? VoiceState.tr("memos.showLess") : VoiceState.tr("memos.showMore"))
                                textFormat: Text.PlainText
                                color: VoiceStyle.accent
                                font.pixelSize: VoiceStyle.typeCaption
                                font.weight: Font.Bold
                                renderType: Text.NativeRendering
                            }
                        }
                    }
                }

                // Row 4: Clean Action Bar (Transcribe, Speak, Copy, Type, Rename, Export, Safe Delete)
                Flow {
                    Layout.fillWidth: true
                    spacing: 6

                    component MemoBtn: MouseArea {
                        id: mb
                        property string lbl: ""
                        property string icon: ""
                        property bool danger: false
                        property bool highlight: false
                        implicitWidth: mbRow.implicitWidth + 14
                        implicitHeight: 24
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        Rectangle {
                            anchors.fill: parent
                            radius: VoiceStyle.radiusButton
                            color: mb.danger && mb.highlight ? VoiceStyle.danger
                                : (mb.containsMouse ? VoiceStyle.fillHover : VoiceStyle.surface)
                            border.width: 1
                            border.color: mb.danger ? VoiceStyle.danger : (mb.highlight ? VoiceStyle.accent : VoiceStyle.hairline)
                        }
                        RowLayout {
                            id: mbRow
                            anchors.centerIn: parent
                            spacing: 4
                            MaterialSymbol {
                                visible: !VoiceStyle.isAnsi && mb.icon.length > 0
                                text: mb.icon
                                iconSize: 13
                                color: (mb.danger && mb.highlight) ? VoiceStyle.inkOnAccent
                                    : (mb.danger ? VoiceStyle.danger : (mb.highlight ? VoiceStyle.accent : VoiceStyle.subtext))
                            }
                            Text {
                                text: VoiceStyle.say(mb.lbl)
                                textFormat: Text.PlainText
                                color: (mb.danger && mb.highlight) ? VoiceStyle.inkOnAccent
                                    : (mb.danger ? VoiceStyle.danger : VoiceStyle.text)
                                font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                                font.pixelSize: VoiceStyle.typeCaption
                                font.weight: mb.highlight ? Font.Bold : Font.Normal
                                renderType: Text.NativeRendering
                            }
                        }
                    }

                    MemoBtn {
                        icon: "subtitles"
                        highlight: memoCard.isTranscribing
                        lbl: memoCard.isTranscribing ? VoiceState.tr("status.transcribing") : VoiceState.tr("action.transcribe")
                        onClicked: VoiceState.transcribeMemo(memoCard.modelData.id, memoCard.modelData.path)
                    }
                    MemoBtn {
                        visible: memoCard.hasTranscript
                        icon: "content_copy"
                        lbl: VoiceState.tr("action.copy")
                        onClicked: VoiceState.injectText(memoCard.modelData.transcript, "copy")
                    }
                    MemoBtn {
                        visible: memoCard.hasTranscript
                        icon: "keyboard"
                        lbl: VoiceState.tr("action.type")
                        onClicked: VoiceState.injectText(memoCard.modelData.transcript, "type")
                    }
                    MemoBtn {
                        visible: memoCard.hasTranscript
                        icon: "volume_up"
                        lbl: VoiceState.tr("action.speak")
                        onClicked: VoiceState.speakText(memoCard.modelData.transcript)
                    }
                    MemoBtn {
                        icon: memoCard.editingTitle ? "check" : "edit"
                        highlight: memoCard.editingTitle
                        lbl: memoCard.editingTitle ? VoiceState.tr("action.save") : VoiceState.tr("action.rename")
                        onClicked: {
                            if (memoCard.editingTitle) {
                                VoiceState.renameMemo(memoCard.modelData.id, renameInput.text)
                                memoCard.editingTitle = false
                            } else {
                                memoCard.editingTitle = true
                                renameInput.forceActiveFocus()
                                renameInput.selectAll()
                            }
                        }
                    }
                    MemoBtn {
                        icon: "download"
                        lbl: `${VoiceState.tr("action.export")} .${VoiceState.memoExportFormat}`
                        onClicked: VoiceState.exportMemo(memoCard.modelData.id)
                    }
                    MemoBtn {
                        icon: "delete"
                        danger: true
                        highlight: memoCard.confirmDel
                        lbl: memoCard.confirmDel ? VoiceState.tr("memos.confirmDelete") : VoiceState.tr("action.delete")
                        onClicked: {
                            if (memoCard.confirmDel) {
                                delResetTimer.stop()
                                VoiceState.deleteMemo(memoCard.modelData.id)
                            } else {
                                memoCard.confirmDel = true
                                delResetTimer.restart()
                            }
                        }
                    }
                }
            }
        }
    }
}
