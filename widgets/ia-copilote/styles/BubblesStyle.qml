pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import ".."

// Bulles: a messenger. The questions on the right in the accent, the answers on the left; a head like the native
// widgets' (glyph and name, the model as a chip, the actions), the quick prompts and the command mode as chips,
// and a pill to write in. iRiS: a round badge beside each answer, soft tonal bubbles, the accent on the keys; Prism:
// no bubbles on the slab, each question a bold heading and the live answer under a line of light.
Item {
    id: style
    required property var w
    readonly property var copilotService: w.copilotService
    // How the shared pages (settings, models, backends, quick prompts) dress in this style.
    readonly property var skin: ({ family: style.w.effectiveFontFamily, round: 1.0, caps: false, prefix: "" })
    readonly property color ink: style.w.surfaceInk
    readonly property real k: style.w.scaleFactor
    readonly property real gap: Math.round(8 * style.k)
    readonly property color onAccent: ColorUtils.ensureReadable(Appearance.colors.colOnPrimary, style.w.colAccent, 4.5)
    readonly property bool iris: style.w.designIris
    readonly property bool prism: style.w.designPrism
    readonly property real bubbleRadius: style.iris ? Math.round(20 * style.k) : Math.min(style.w.radiusCard, Math.round(16 * style.k))

    component Chip: Rectangle {
        id: chip
        property string glyph: ""
        // A small filled dot instead of a glyph, for a state (the model online).
        property bool dot: false
        property string label: ""
        // The most room the label may take; longer labels end in "…".
        property real labelRoom: Infinity
        property color tint: style.ink
        property bool lit: false
        property var action: null
        readonly property bool hovered: chipHover.hovered
        implicitHeight: Math.round(24 * style.k)
        // Prism writes its chips as spaced capitals, no pill around them.
        implicitWidth: chipRow.implicitWidth + (style.prism ? 0 : Math.round(18 * style.k))
        radius: height / 2
        color: style.prism ? "transparent"
            : chip.lit ? ColorUtils.applyAlpha(chip.tint, style.iris ? 0.22 : 0.18) : ColorUtils.applyAlpha(style.ink, chipHover.hovered ? 0.12 : 0.06)
        border.width: style.w.designed ? 0 : 1
        border.color: chip.lit ? ColorUtils.applyAlpha(chip.tint, 0.5) : ColorUtils.applyAlpha(style.ink, 0.10)
        RowLayout {
            id: chipRow
            anchors.centerIn: parent
            spacing: Math.round(4 * style.k)
            Rectangle {
                visible: chip.dot && !style.prism
                implicitWidth: Math.round(7 * style.k)
                implicitHeight: implicitWidth
                radius: width / 2
                color: chip.tint
            }
            MaterialSymbol {
                visible: !chip.dot && chip.glyph.length > 0 && !style.prism
                text: chip.glyph
                iconSize: Math.round(13 * style.k)
                color: chip.lit || style.iris ? chip.tint : ColorUtils.applyAlpha(style.ink, 0.75)
            }
            StyledText {
                Layout.maximumWidth: chip.labelRoom
                elide: Text.ElideRight
                text: chip.label
                font.pixelSize: Math.round(style.w.typeFootnote * (style.prism ? 0.9 : 1) * style.k)
                font.weight: chip.lit || style.w.designed ? Font.DemiBold : Font.Normal
                font.capitalization: style.prism ? Font.AllUppercase : Font.MixedCase
                font.letterSpacing: style.prism ? Math.round(1.4 * style.k) : 0
                color: chip.lit ? chip.tint : ColorUtils.applyAlpha(style.ink, style.prism ? (chipHover.hovered ? 0.9 : 0.55) : 0.8)
            }
        }
        HoverHandler { id: chipHover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: if (typeof chip.action === "function") chip.action() }
    }

    // A question: on the right, in the accent. In Prism, a bold heading on the left under a small "You".
    component Mine: Rectangle {
        id: mine
        property string text: ""
        property bool past: false
        Layout.alignment: style.prism ? Qt.AlignLeft : Qt.AlignRight
        Layout.fillWidth: style.prism
        Layout.maximumWidth: style.prism ? style.width : style.width * 0.8
        // The text's implicit width already counts its padding.
        implicitWidth: style.prism ? style.width : Math.min(mineText.implicitWidth, style.width * 0.8)
        implicitHeight: mineColumn.implicitHeight
        radius: style.bubbleRadius
        bottomRightRadius: style.iris ? Math.round(6 * style.k) : style.bubbleRadius
        color: style.prism ? "transparent" : style.w.colAccent
        opacity: style.prism && mine.past ? 0.5 : 1
        Column {
            id: mineColumn
            width: parent.width
            Caps {
                visible: style.prism
                w: style.w
                text: Translation.tr("You")
            }
            StyledText {
                id: mineText
                width: parent.width
                padding: style.prism ? 0 : Math.round(9 * style.k)
                text: mine.text
                wrapMode: Text.Wrap
                font.pixelSize: Math.round((style.prism ? style.w.typeTitle : style.w.typeLabel) * style.k)
                font.family: style.w.effectiveFontFamily
                font.weight: style.prism ? Font.Bold : style.iris ? Font.DemiBold : Font.Normal
                lineHeight: style.prism ? 1.1 : 1
                color: style.prism ? style.ink : style.onAccent
            }
        }
    }
    // An answer: on the left, on a quiet fill. iRiS sets a round badge beside it; Prism drops the bubble and lights the
    // live answer with a line down its side.
    component Theirs: Item {
        id: theirs
        property string text: ""
        property bool live: false
        // The newest answer on screen: Prism lights it and quiets the others.
        property bool last: false
        // As wide as its text, up to nine tenths of the widget; a thinking bubble takes the full width.
        // Code and tables need the room; reasoning too.
        readonly property bool wide: (theirs.live && copilotService.isReasoning && copilotService.showReasoningText) || /```|^\s*\|/m.test(theirs.text)
        // Room taken on the left before the bubble: the badge, or the line of light.
        readonly property real lead: style.iris ? badge.width + Math.round(8 * style.k) : style.prism ? Math.round(12 * style.k) : 0
        Layout.alignment: Qt.AlignLeft
        Layout.fillWidth: style.prism
        Layout.preferredWidth: style.prism ? -1 : theirs.lead + Math.min(style.width * 0.9 - theirs.lead, theirs.wide ? style.width
            : Math.max(Math.round(48 * style.k), Math.ceil(Math.max(natural.implicitWidth * 1.06, theirsWait.visible ? theirsWait.implicitWidth : 0)) + Math.round(20 * style.k)))
        implicitHeight: bubble.implicitHeight
        opacity: style.prism && !theirs.last ? 0.5 : 1

        Badge {
            id: badge
            visible: style.iris
            w: style.w
            size: Math.round(26 * style.k)
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            glyph: theirs.live && copilotService.isReasoning ? "psychology_alt" : "auto_awesome"
            tint: theirs.live && copilotService.isReasoning ? style.w.colThinking : style.w.colAccent
        }
        Beam {
            visible: style.prism && theirs.last
            w: style.w
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.topMargin: Math.round(2 * style.k)
        }
        Rectangle {
            id: bubble
            x: theirs.lead
            width: theirs.width - theirs.lead
            implicitHeight: theirsColumn.implicitHeight + (style.prism ? 0 : Math.round(18 * style.k))
            radius: style.bubbleRadius
            bottomLeftRadius: style.iris ? Math.round(6 * style.k) : style.bubbleRadius
            color: style.prism ? "transparent" : ColorUtils.applyAlpha(style.ink, style.iris ? 0.06 : 0.07)
            border.width: style.w.designed ? 0 : 1
            border.color: theirs.live && copilotService.isReasoning ? ColorUtils.applyAlpha(style.w.colThinking, 0.5) : ColorUtils.applyAlpha(style.ink, 0.10)
            // The text's natural width, its longest line unwrapped: the bubble hugs it.
            StyledText {
                id: natural
                visible: false
                textFormat: Text.PlainText
                text: theirs.text.replace(/\*\*|__|`|^#+\s*/gm, "")
                font.pixelSize: Math.round(style.w.typeLabel * style.k)
                font.family: style.w.effectiveFontFamily
            }
            ColumnLayout {
                id: theirsColumn
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: style.prism ? 0 : Math.round(9 * style.k)
                spacing: Math.round(4 * style.k)
                StyledText {
                    visible: theirs.live && copilotService.isReasoning && copilotService.showReasoningText && copilotService.reasoningText.length > 0
                    Layout.fillWidth: true
                    text: copilotService.reasoningText.slice(-240)
                    font.pixelSize: Math.round(style.w.typeFootnote * style.k)
                    font.italic: true
                    color: style.w.colThinking
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideLeft
                }
                WaitingLabel {
                    id: theirsWait
                    w: style.w
                    visible: theirs.live && style.w.awaitingAnswer && !(copilotService.isReasoning && copilotService.showReasoningText)
                }
                AnswerText {
                    id: theirsAnswer
                    Layout.fillWidth: true
                    w: style.w
                    visible: theirs.text.length > 0
                    markdownText: theirs.text
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: style.gap

        // Head.
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(6 * style.k)
            // The family face already writes the name: then only the model and the actions.
            MaterialSymbol {
                visible: !style.w.faceHolds
                text: "psychology"
                iconSize: Math.round(18 * style.k)
                color: style.w.colAccent
            }
            StyledText {
                visible: !style.w.faceHolds
                text: style.w.widgetTitle
                font.pixelSize: Math.round(style.w.typeMeta * style.k)
                font.family: style.w.widgetTitleFamily
                font.weight: style.w.widgetLabelWeight
                color: style.w.colAccent
            }
            Item { Layout.fillWidth: true; visible: !style.w.faceHolds }
            Chip {
                labelRoom: style.width * (style.w.faceHolds ? 0.55 : 0.32)
                dot: copilotService.serverOnline
                glyph: "cloud_off"
                tint: copilotService.serverOnline ? (style.iris ? style.w.colAccent : style.w.colSuccess) : style.w.colError
                lit: !copilotService.serverOnline || style.iris
                label: style.w.modelLabel
                action: () => style.w.togglePanel("ModelSelector")
            }
            Item { Layout.fillWidth: true; visible: style.w.faceHolds }
            IconButton {
                visible: copilotService.modelSupportsReasoning
                w: style.w; glyph: "psychology_alt"; tint: style.w.colThinking
                on: copilotService.reasoningActive
                tip: copilotService.reasoningActive ? Translation.tr("Reasoning on") : Translation.tr("Reasoning off")
                run: () => copilotService.reasoningActive = !copilotService.reasoningActive
            }
            IconButton { w: style.w; glyph: "dns"; tip: Translation.tr("Backends"); on: style.w.showBackendEditor; run: () => style.w.togglePanel("BackendEditor") }
            IconButton { w: style.w; glyph: "settings"; tip: Translation.tr("Settings"); on: style.w.showSettings; run: () => style.w.togglePanel("Settings") }
        }

        // The conversation.
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            // Nothing asked yet: what the widget is for, as the native widgets say it.
            ColumnLayout {
                anchors.centerIn: parent
                width: parent.width
                visible: style.w.conversationEmpty
                spacing: Math.round(6 * style.k)
                Rectangle {
                    visible: !style.prism
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: Math.round(40 * style.k)
                    implicitHeight: implicitWidth
                    radius: width / 2
                    color: ColorUtils.applyAlpha(style.w.colAccent, 0.16)
                    MaterialSymbol {
                        anchors.centerIn: parent
                        text: style.w.alive ? "chat" : "power_off"
                        iconSize: Math.round(20 * style.k)
                        color: style.w.colAccent
                    }
                }
                StyledText {
                    Layout.fillWidth: true
                    horizontalAlignment: style.prism ? Text.AlignLeft : Text.AlignHCenter
                    text: style.w.alive ? Translation.tr("Ask your first question") : Translation.tr("No model loaded")
                    font.pixelSize: Math.round((style.prism ? style.w.typeTitle : style.w.typeLabel) * style.k)
                    font.weight: style.prism ? Font.Bold : Font.DemiBold
                    color: style.ink
                }
                StyledText {
                    Layout.fillWidth: true
                    horizontalAlignment: style.prism ? Text.AlignLeft : Text.AlignHCenter
                    text: style.w.alive ? Translation.tr("A question, or a command to run on this computer")
                        : Translation.tr("Pick a model from the chip above")
                    font.pixelSize: Math.round(style.w.typeFootnote * style.k)
                    color: ColorUtils.applyAlpha(style.ink, 0.6)
                    wrapMode: Text.Wrap
                }
            }

            Flickable {
                id: chat
                anchors.fill: parent
                visible: !style.w.conversationEmpty
                clip: true
                contentWidth: width
                contentHeight: Math.max(chat.height, thread.implicitHeight)
                boundsBehavior: Flickable.StopAtBounds
                // Follows the answer while the view is at the bottom.
                property bool pinned: true
                onMovementEnded: chat.pinned = chat.contentY >= chat.contentHeight - chat.height - 4
                onContentHeightChanged: if (chat.pinned) chat.contentY = Math.max(0, chat.contentHeight - chat.height)

                ColumnLayout {
                    id: thread
                    width: chat.width
                    // A short conversation sits on the prompt, as in a messenger.
                    y: Math.max(0, chat.height - thread.implicitHeight)
                    spacing: Math.round((style.prism ? 10 : 6) * style.k)

                    Repeater {
                        model: style.w.pastTurns
                        delegate: ColumnLayout {
                            id: turn
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            spacing: Math.round(6 * style.k)
                            Mine { text: turn.modelData.q; past: true }
                            Theirs {
                                text: turn.modelData.a
                                visible: turn.modelData.a.length > 0
                                last: !style.w.hasLiveTurn && turn.index === style.w.pastTurns.length - 1
                            }
                        }
                    }
                    Mine { visible: copilotService.lastQuestion.length > 0; text: copilotService.lastQuestion }
                    Theirs {
                        visible: style.w.hasLiveTurn
                        live: true
                        last: true
                        text: copilotService.lastAnswer
                    }
                    CommandNotices { w: style.w; Layout.fillWidth: true }
                    // The answer's actions, under it.
                    RowLayout {
                        visible: copilotService.lastAnswer.length > 0 && !copilotService.isGenerating
                        spacing: Math.round(2 * style.k)
                        IconButton { w: style.w; glyph: "content_copy"; tip: Translation.tr("Copy"); size: Math.round(22 * style.k); run: () => copilotService.copyToClipboard(copilotService.lastAnswer) }
                        IconButton { w: style.w; glyph: "save"; tip: Translation.tr("Export the conversation"); size: Math.round(22 * style.k); run: () => style.w.exportConversation() }
                        IconButton { w: style.w; glyph: "delete_sweep"; tip: Translation.tr("Clear conversation"); size: Math.round(22 * style.k); run: () => style.w.newConversation() }
                    }
                }
            }
        }

        // Command mode and quick prompts. The strip fades out where more chips follow; the wheel scrolls it.
        Flickable {
            id: strip
            readonly property bool moreLeft: strip.contentX > 1
            readonly property bool moreRight: strip.contentX < strip.contentWidth - strip.width - 1
            Layout.fillWidth: true
            implicitHeight: Math.round(24 * style.k)
            layer.enabled: strip.moreLeft || strip.moreRight
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: stripFade
                // A soft edge: the mask's alpha around one half fades the chips out smoothly.
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
            }
            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: event => {
                    const delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x
                    strip.contentX = Math.max(0, Math.min(strip.contentWidth - strip.width, strip.contentX - delta / 2))
                }
            }
            contentWidth: chips.implicitWidth
            contentHeight: height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            RowLayout {
                id: chips
                height: parent.height
                spacing: Math.round((style.prism ? 14 : 5) * style.k)
                Chip {
                    glyph: copilotService.commandMode === "turbo" ? "bolt" : copilotService.commandMode === "full" ? "terminal" : "lock"
                    label: style.w.commandModeLabel
                    tint: copilotService.commandMode === "turbo" ? style.w.colWarning : style.w.colAccent
                    lit: copilotService.commandMode === "turbo"
                    action: () => style.w.togglePanel("Settings")
                    StyledToolTip {
                        text: copilotService.commandMode === "turbo"
                            ? Translation.tr("In Turbo mode, every command runs at once without confirmation, sudo included (the password is asked in a desktop window). Only commands suggested after a web search are asked first.")
                            : copilotService.commandMode === "full" ? Translation.tr("Every command asks for confirmation.")
                            : Translation.tr("Only whitelisted read commands can run.")
                    }
                }
                Rectangle { visible: !style.w.designed; implicitWidth: 1; implicitHeight: Math.round(14 * style.k); color: ColorUtils.applyAlpha(style.ink, 0.15) }
                Repeater {
                    model: copilotService.quickPromptsSorted
                    delegate: Chip {
                        required property var modelData
                        glyph: modelData.icon || "chat_bubble"
                        label: modelData.label || ""
                        lit: copilotService.selectedQuickPromptId === modelData.id
                        tint: style.w.colAccent
                        action: () => copilotService.toggleQuickPrompt(modelData.id)
                    }
                }
            }
        }

        Item {
            id: stripFade
            visible: false
            layer.enabled: true
            width: strip.width
            height: strip.height
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: strip.moreLeft ? "transparent" : "white" }
                    GradientStop { position: 0.10; color: "white" }
                    GradientStop { position: 0.84; color: "white" }
                    GradientStop { position: 1.0; color: strip.moreRight ? "transparent" : "white" }
                }
            }
        }

        // The pill. iRiS: a soft tonal pill; Prism: the line the question is written on.
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Math.round((style.w.designed ? 40 : 38) * style.k)
            radius: style.prism ? 0 : height / 2
            color: style.prism ? "transparent" : ColorUtils.applyAlpha(style.ink, field.field.activeFocus ? 0.10 : style.iris ? 0.06 : 0.07)
            border.width: style.w.designed ? 0 : 1
            border.color: field.field.activeFocus ? ColorUtils.applyAlpha(style.w.colAccent, 0.6) : ColorUtils.applyAlpha(style.ink, 0.12)
            Rectangle {
                visible: style.prism
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1
                color: field.field.activeFocus ? ColorUtils.applyAlpha(style.w.colAccent, 0.7) : ColorUtils.applyAlpha(style.ink, 0.16)
            }
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: style.prism ? 0 : Math.round(16 * style.k)
                anchors.rightMargin: style.prism ? 0 : Math.round((style.iris ? 3 : 5) * style.k)
                anchors.bottomMargin: style.prism ? Math.round(4 * style.k) : 0
                spacing: Math.round(8 * style.k)
                PromptField {
                    id: field
                    w: style.w
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    placeholder: copilotService.selectedQuickPrompt
                        ? Translation.tr("%1: write the text…").arg(copilotService.selectedQuickPrompt.label)
                        : Translation.tr("Ask a question or type a system command…")
                }
                SendKey {
                    visible: style.w.designed
                    w: style.w
                    ready: !field.empty
                    send: () => field.submit()
                }
                Rectangle {
                    visible: !style.w.designed
                    Layout.preferredWidth: Math.round(28 * style.k)
                    Layout.preferredHeight: Layout.preferredWidth
                    radius: width / 2
                    color: copilotService.isGenerating ? style.w.colError
                        : field.empty ? ColorUtils.applyAlpha(style.ink, 0.10) : style.w.colAccent
                    Behavior on color { ColorAnimation { duration: style.w.motionFast } }
                    MaterialSymbol {
                        anchors.centerIn: parent
                        text: copilotService.isGenerating ? "stop" : "arrow_upward"
                        iconSize: Math.round(16 * style.k)
                        color: copilotService.isGenerating ? ColorUtils.ensureReadable(Appearance.colors.colOnError, style.w.colError, 4.5)
                            : field.empty ? ColorUtils.applyAlpha(style.ink, 0.5) : style.onAccent
                    }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: copilotService.isGenerating ? copilotService.stopGeneration() : field.submit() }
                }
            }
        }
    }
}
