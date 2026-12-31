pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import "../state"

// Visual iNiR-Settings-style Voice Routine Builder:
// Live Dictate Phrase, Name/Aliases/Icon, Ordered Multi-Step Pipeline, ▶ Test Draft,
// and delegated 5-category RoutineActionPicker.
ColumnLayout {
    id: root
    spacing: 10

    property string editId: ""
    property string draftName: ""
    property string draftPhrase: ""
    property string draftAliases: ""
    property string draftIcon: "rocket_launch"
    property bool draftEnabled: true
    property var draftActions: []

    signal cancelled()
    signal saved()

    readonly property bool canSave: root.draftPhrase.trim().length > 0 && (root.draftActions?.length ?? 0) > 0
    readonly property bool isDictatingPhrase: VoiceState.recording && VoiceState.captureIntent === "phrase"

    Connections {
        target: VoiceState
        function onPhraseDictated(txt: string): void {
            if (!root.visible) return
            root.draftPhrase = txt
            if (!root.draftName.trim()) {
                root.draftName = txt.charAt(0).toUpperCase() + txt.slice(1)
            }
        }
    }

    function loadDraft(obj: var): void {
        const r = obj || {}
        root.editId = String(r.id || "")
        root.draftName = String(r.name || "")
        root.draftPhrase = String(r.phrase || "")
        root.draftAliases = String(r.aliases || "")
        root.draftIcon = String(r.icon || "rocket_launch")
        root.draftEnabled = r.enabled !== false
        root.draftActions = Array.isArray(r.actions) ? r.actions.slice() : []
        actionPicker.appQuery = ""
        if (!VoiceState.appsLoaded) VoiceState.refreshApps()
    }

    function pushAction(act: var): void {
        root.draftActions = (root.draftActions || []).concat([act])
    }

    function removeAction(idx: int): void {
        root.draftActions = (root.draftActions || []).filter((_, i) => i !== idx)
    }

    function moveAction(idx: int, delta: int): void {
        const list = (root.draftActions || []).slice()
        const target = idx + delta
        if (target < 0 || target >= list.length) return
        const tmp = list[idx]
        list[idx] = list[target]
        list[target] = tmp
        root.draftActions = list
    }

    function typeBadge(t: string): string {
        if (t === "app") return "APP"
        if (t === "url") return "WEB"
        if (t === "media_audio") return "AUDIO"
        if (t === "media_video") return "VIDEO"
        if (t === "shell_action") return "iNiR"
        if (t === "timer") return "TIMER"
        if (t === "speak") return "TTS"
        if (t === "notify") return "MSG"
        if (t === "wait") return "WAIT"
        return "SH"
    }

    function badgeColor(t: string): color {
        if (t === "media_audio" || t === "media_video") return VoiceStyle.success
        if (t === "speak" || t === "notify") return VoiceStyle.warning
        return VoiceStyle.accent
    }

    // ── Top Sticky Header (VoiceButton Back · Title · ▶ Test · Save) ──
    RowLayout {
        Layout.fillWidth: true
        spacing: 7

        VoiceButton {
            compact: true
            glyph: "arrow_back"
            text: VoiceState.tr("routines.back")
            onClicked: root.cancelled()
        }

        StyledText {
            Layout.fillWidth: true
            text: VoiceStyle.say(root.editId ? VoiceState.tr("routines.editTitle") : VoiceState.tr("routines.newTitle"))
            color: VoiceStyle.text
            font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
            font.pixelSize: VoiceStyle.typeLabel
            font.weight: VoiceStyle.weight(Font.Bold)
            elide: Text.ElideRight
        }

        VoiceButton {
            visible: (root.draftActions?.length ?? 0) > 0
            compact: true
            selected: true
            glyph: "play_arrow"
            text: VoiceState.tr("routines.testBtn")
            onClicked: VoiceState.testRoutineDraft(root.draftActions)
        }

        VoiceButton {
            compact: true
            emphasized: true
            enabled: root.canSave
            glyph: "check"
            text: VoiceState.tr("routines.saveRoutine")
            onClicked: {
                VoiceState.saveRoutine({
                    id: root.editId,
                    name: root.draftName.trim() || root.draftPhrase.trim(),
                    phrase: root.draftPhrase.trim(),
                    aliases: root.draftAliases.trim(),
                    icon: root.draftIcon,
                    enabled: root.draftEnabled,
                    actions: root.draftActions
                })
                root.saved()
            }
        }
    }

    // ── Scrollable Builder Body ──
    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentWidth: width
        contentHeight: bodyCol.implicitHeight + 10
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: bodyCol
            width: parent.width
            spacing: 10

            // ── 1. Trigger & Identity Card ──
            VoicePlate {
                Layout.fillWidth: true
                implicitHeight: trigCol.implicitHeight + 22
                radius: VoiceStyle.radiusCard
                color: VoiceStyle.fill
                lit: root.isDictatingPhrase

                ColumnLayout {
                    id: trigCol
                    anchors.fill: parent
                    anchors.margins: 11
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 7
                        Rectangle {
                            implicitWidth: 20; implicitHeight: 20
                            radius: VoiceStyle.pillRadius(height)
                            color: VoiceStyle.tintFill(VoiceStyle.accent)
                            Text { anchors.centerIn: parent; text: "1"; color: VoiceStyle.accent; font.family: VoiceStyle.fontMono; font.pixelSize: VoiceStyle.typeMicro; font.weight: Font.Bold }
                        }
                        StyledText {
                            text: VoiceStyle.say(VoiceState.tr("routines.sectionTrigger"))
                            color: VoiceStyle.text
                            font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                            font.pixelSize: VoiceStyle.typeMeta
                            font.weight: VoiceStyle.weight(Font.Bold)
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 7

                        Rectangle {
                            Layout.fillWidth: true; implicitHeight: 32; radius: VoiceStyle.radiusButton
                            color: VoiceStyle.formPlate; border.width: 1; border.color: nameInput.activeFocus ? VoiceStyle.accent : VoiceStyle.plateEdge
                            TextInput {
                                id: nameInput; anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                                verticalAlignment: TextInput.AlignVCenter; color: VoiceStyle.text
                                font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                                font.pixelSize: VoiceStyle.typeCaption; clip: true
                                text: root.draftName
                                onTextChanged: if (root.draftName !== text) root.draftName = text
                                Text { visible: !nameInput.text; anchors.verticalCenter: parent.verticalCenter; text: VoiceState.tr("routines.namePlaceholder"); color: VoiceStyle.muted; font.pixelSize: VoiceStyle.typeCaption }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true; implicitHeight: 32; radius: VoiceStyle.radiusButton
                            color: VoiceStyle.formPlate; border.width: 1
                            border.color: root.isDictatingPhrase ? VoiceStyle.warning : (phraseInput.activeFocus ? VoiceStyle.accent : VoiceStyle.plateEdge)

                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 4; spacing: 4
                                TextInput {
                                    id: phraseInput; Layout.fillWidth: true; verticalAlignment: TextInput.AlignVCenter
                                    color: VoiceStyle.text; font.family: VoiceStyle.fontMono; font.pixelSize: VoiceStyle.typeCaption; clip: true
                                    text: root.draftPhrase
                                    onTextChanged: if (root.draftPhrase !== text) root.draftPhrase = text
                                    Text { visible: !phraseInput.text; anchors.verticalCenter: parent.verticalCenter; text: VoiceState.tr("routines.phrasePlaceholder"); color: VoiceStyle.muted; font.pixelSize: VoiceStyle.typeCaption }
                                }
                                MouseArea {
                                    implicitWidth: 24; implicitHeight: 24; cursorShape: Qt.PointingHandCursor
                                    onClicked: VoiceState.startCapture("phrase", false)
                                    Rectangle { anchors.fill: parent; radius: VoiceStyle.pillRadius(height); color: root.isDictatingPhrase ? VoiceStyle.warning : VoiceStyle.tintFill(VoiceStyle.accent) }
                                    MaterialSymbol { visible: !VoiceStyle.isAnsi; anchors.centerIn: parent; text: root.isDictatingPhrase ? "stop" : "mic"; iconSize: 14; color: root.isDictatingPhrase ? VoiceStyle.inkOnAccent : VoiceStyle.accent }
                                    Text { visible: VoiceStyle.isAnsi; anchors.centerIn: parent; text: root.isDictatingPhrase ? "[]" : "M"; color: root.isDictatingPhrase ? VoiceStyle.inkOnAccent : VoiceStyle.accent; font.family: VoiceStyle.fontMono; font.pixelSize: VoiceStyle.typeMicro }
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true; implicitHeight: 30; radius: VoiceStyle.radiusButton
                        color: VoiceStyle.formPlate; border.width: 1; border.color: aliasInput.activeFocus ? VoiceStyle.accent : VoiceStyle.plateEdge
                        TextInput {
                            id: aliasInput; anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                            verticalAlignment: TextInput.AlignVCenter; color: VoiceStyle.text
                            font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                            font.pixelSize: VoiceStyle.typeCaption; clip: true
                            text: root.draftAliases
                            onTextChanged: if (root.draftAliases !== text) root.draftAliases = text
                            Text { visible: !aliasInput.text; anchors.verticalCenter: parent.verticalCenter; text: VoiceState.tr("routines.aliasesPlaceholder"); color: VoiceStyle.muted; font.pixelSize: VoiceStyle.typeCaption }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true; spacing: 5; visible: !VoiceStyle.isAnsi
                        Repeater {
                            model: ["rocket_launch", "self_improvement", "school", "sports_esports", "headphones", "work", "nightlight", "bolt", "public", "terminal"]
                            delegate: MouseArea {
                                id: icoBtn
                                required property string modelData
                                readonly property bool sel: root.draftIcon === modelData
                                implicitWidth: 28; implicitHeight: 28; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: root.draftIcon = icoBtn.modelData
                                Rectangle {
                                    anchors.fill: parent; radius: VoiceStyle.radiusButton
                                    color: icoBtn.sel ? VoiceStyle.tintFill(VoiceStyle.accent) : (icoBtn.containsMouse ? VoiceStyle.fillHover : VoiceStyle.formPlate)
                                    border.width: VoiceStyle.isIris && !icoBtn.sel ? 0 : 1
                                    border.color: icoBtn.sel ? VoiceStyle.accent : VoiceStyle.plateEdge
                                }
                                MaterialSymbol { anchors.centerIn: parent; text: icoBtn.modelData; iconSize: 15; color: icoBtn.sel ? VoiceStyle.accent : VoiceStyle.subtext }
                            }
                        }
                        Item { Layout.fillWidth: true }
                    }
                }
            }

            // ── 2. Actions Pipeline Card ──
            VoicePlate {
                Layout.fillWidth: true
                implicitHeight: stepsCol.implicitHeight + 22
                radius: VoiceStyle.radiusCard
                color: VoiceStyle.fill
                lit: (root.draftActions?.length ?? 0) > 0

                ColumnLayout {
                    id: stepsCol
                    anchors.fill: parent
                    anchors.margins: 11
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true; spacing: 7
                        Rectangle {
                            implicitWidth: 20; implicitHeight: 20; radius: VoiceStyle.pillRadius(height); color: VoiceStyle.tintFill(VoiceStyle.accent)
                            Text { anchors.centerIn: parent; text: "2"; color: VoiceStyle.accent; font.family: VoiceStyle.fontMono; font.pixelSize: VoiceStyle.typeMicro; font.weight: Font.Bold }
                        }
                        StyledText {
                            text: VoiceStyle.say(`${VoiceState.tr("routines.sectionSteps")} (${root.draftActions?.length ?? 0})`)
                            color: VoiceStyle.text
                            font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                            font.pixelSize: VoiceStyle.typeMeta
                            font.weight: VoiceStyle.weight(Font.Bold)
                        }
                        Item { Layout.fillWidth: true }
                        StyledText { text: VoiceStyle.say(VoiceState.tr("routines.orderHint")); color: VoiceStyle.muted; font.pixelSize: VoiceStyle.typeCaption }
                    }

                    StyledText {
                        visible: (root.draftActions?.length ?? 0) === 0
                        Layout.fillWidth: true
                        text: VoiceStyle.say(VoiceState.tr("routines.stepsEmpty"))
                        color: VoiceStyle.muted
                        font.pixelSize: VoiceStyle.typeCaption
                        wrapMode: Text.WordWrap
                    }

                    Repeater {
                        model: root.draftActions
                        delegate: Rectangle {
                            id: stepRow
                            required property var modelData
                            required property int index
                            readonly property color bCol: root.badgeColor(String(modelData?.type || ""))
                            Layout.fillWidth: true; implicitHeight: 32; radius: VoiceStyle.radiusButton
                            color: VoiceStyle.formPlate; border.width: VoiceStyle.isIris ? 0 : 1; border.color: VoiceStyle.plateEdge

                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 6; spacing: 7
                                Text { text: `${stepRow.index + 1}.`; color: VoiceStyle.muted; font.family: VoiceStyle.fontMono; font.pixelSize: VoiceStyle.typeCaption; font.weight: Font.Bold }
                                MaterialSymbol { visible: !VoiceStyle.isAnsi; text: VoiceState.actionIcon(stepRow.modelData); iconSize: 15; color: stepRow.bCol }
                                Rectangle {
                                    implicitWidth: badgeTxt.implicitWidth + 8; implicitHeight: 17; radius: VoiceStyle.isAnsi ? 0 : 4; color: VoiceStyle.tintFill(stepRow.bCol)
                                    Text { id: badgeTxt; anchors.centerIn: parent; text: root.typeBadge(String(stepRow.modelData?.type || "")); color: stepRow.bCol; font.family: VoiceStyle.fontMono; font.pixelSize: VoiceStyle.typeMicro; font.weight: Font.Bold }
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: VoiceState.actionSummary(stepRow.modelData)
                                    textFormat: Text.PlainText
                                    color: VoiceStyle.text
                                    font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                                    font.pixelSize: VoiceStyle.typeCaption
                                    elide: Text.ElideRight
                                    renderType: Text.NativeRendering
                                }
                                MouseArea {
                                    visible: stepRow.index > 0; implicitWidth: 20; implicitHeight: 20; cursorShape: Qt.PointingHandCursor
                                    onClicked: root.moveAction(stepRow.index, -1)
                                    Text { anchors.centerIn: parent; text: "↑"; color: VoiceStyle.subtext; font.pixelSize: VoiceStyle.typeCaption }
                                }
                                MouseArea {
                                    visible: stepRow.index < (root.draftActions?.length ?? 0) - 1; implicitWidth: 20; implicitHeight: 20; cursorShape: Qt.PointingHandCursor
                                    onClicked: root.moveAction(stepRow.index, 1)
                                    Text { anchors.centerIn: parent; text: "↓"; color: VoiceStyle.subtext; font.pixelSize: VoiceStyle.typeCaption }
                                }
                                MouseArea {
                                    implicitWidth: 22; implicitHeight: 22; cursorShape: Qt.PointingHandCursor
                                    onClicked: root.removeAction(stepRow.index)
                                    Text { anchors.centerIn: parent; text: "✕"; color: VoiceStyle.danger; font.pixelSize: VoiceStyle.typeCaption }
                                }
                            }
                        }
                    }
                }
            }

            // ── 3. Visual "+ Add Action" Picker ──
            RoutineActionPicker {
                id: actionPicker
                Layout.fillWidth: true
                draftName: root.draftName
                onActionAdded: actionObj => root.pushAction(actionObj)
            }
        }
    }
}
