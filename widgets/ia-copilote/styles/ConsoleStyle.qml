pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import ".."

// Console: a terminal. A status line (who answers, the command mode), the session as a log (❯ question, then the
// answer as it comes, the reasoning as # comments) and a ❯ prompt at the bottom, all in the monospace family.
// iRiS: each exchange in a soft tonal block, the accent on the prompts and the mode; Prism: bare text on the slab,
// spaced capitals for the status, the older exchanges dimmed.
Item {
    id: style
    required property var w
    readonly property var copilotService: w.copilotService
    // How the shared pages (settings, models, backends, quick prompts) dress in this style.
    readonly property var skin: ({ family: style.mono, round: 0.15, caps: false, prefix: "# " })
    // A terminal prints text, not markdown: the emphasis marks go, code and lists stay as written.
    function plain(t: string): string {
        return t.replace(/\*\*([^*\n]+)\*\*/g, "$1").replace(/__([^_\n]+)__/g, "$1")
            .replace(/(^|[^*])\*([^*\n]+)\*/g, "$1$2").replace(/`([^`\n]+)`/g, "$1").replace(/^#{1,6}\s+/gm, "")
    }

    readonly property string mono: Appearance.font.family.monospace
    readonly property int size: Math.round(style.w.typeMeta * style.w.scaleFactor)
    readonly property color ink: style.w.surfaceInk
    readonly property color dim: ColorUtils.applyAlpha(style.ink, 0.55)
    readonly property color faint: ColorUtils.applyAlpha(style.ink, 0.38)
    readonly property real gap: Math.round(8 * style.w.scaleFactor)
    readonly property bool iris: style.w.designIris
    readonly property bool prism: style.w.designPrism
    readonly property real k: style.w.scaleFactor

    // One exchange: a tonal block in iRiS, bare elsewhere; Prism dims the older ones.
    component Block: Rectangle {
        id: block
        default property alias content: inner.data
        property bool past: false
        readonly property real pad: style.iris ? Math.round(10 * style.k) : 0
        Layout.fillWidth: true
        implicitHeight: inner.implicitHeight + 2 * block.pad
        radius: Math.round(16 * style.k)
        color: style.iris ? ColorUtils.applyAlpha(style.ink, 0.05) : "transparent"
        opacity: style.prism && block.past ? 0.42 : 1
        ColumnLayout {
            id: inner
            x: block.pad
            y: block.pad
            width: block.width - 2 * block.pad
            spacing: Math.round(2 * style.k)
        }
    }

    component Rule: Item {
        visible: !style.w.designed
        implicitHeight: 1
        Row {
            anchors.fill: parent
            spacing: Math.round(3 * style.w.scaleFactor)
            Repeater {
                model: Math.ceil(parent.width / Math.round(7 * style.w.scaleFactor))
                Rectangle { width: Math.round(4 * style.w.scaleFactor); height: 1; color: style.faint }
            }
        }
    }
    component Line: Text {
        Layout.fillWidth: true
        font.family: style.mono
        font.pixelSize: style.size
        color: style.ink
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: style.gap

        // Status line: the model (it opens the models) and the command mode; settings at the end.
        RowLayout {
            Layout.fillWidth: true
            spacing: style.gap
            Text {
                Layout.fillWidth: true
                font.family: style.prism ? style.w.effectiveFontFamily : style.mono
                font.pixelSize: style.prism ? Math.round(style.w.typeFootnote * 0.9 * style.k) : style.size
                font.letterSpacing: style.prism ? Math.round(1.6 * style.k) : 0
                font.weight: style.w.designed ? Font.DemiBold : Font.Normal
                font.capitalization: style.prism ? Font.AllUppercase : Font.MixedCase
                color: modelHover.hovered || style.iris ? style.w.colAccent : style.prism ? ColorUtils.applyAlpha(style.ink, 0.5) : style.dim
                elide: Text.ElideRight
                text: (copilotService.serverOnline ? "" : "✕ ") + "copilote@" + style.w.modelLabel.toLowerCase().replace(/\s+/g, "-")
                HoverHandler { id: modelHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: style.w.togglePanel("ModelSelector") }
            }
            Rectangle {
                // iRiS sets the mode in a tonal pill.
                implicitWidth: modeText.implicitWidth + (style.iris ? Math.round(18 * style.k) : 0)
                implicitHeight: modeText.implicitHeight + (style.iris ? Math.round(6 * style.k) : 0)
                radius: height / 2
                color: style.iris ? ColorUtils.applyAlpha(copilotService.commandMode === "turbo" ? style.w.colWarning : style.w.colAccent, 0.2) : "transparent"
                Text {
                    id: modeText
                    anchors.centerIn: parent
                    font.family: style.w.designed ? style.w.effectiveFontFamily : style.mono
                    font.pixelSize: style.prism ? Math.round(style.w.typeFootnote * 0.9 * style.k) : style.size
                    font.letterSpacing: style.prism ? Math.round(1.6 * style.k) : 0
                    font.weight: style.w.designed ? Font.DemiBold : Font.Normal
                    font.capitalization: style.prism ? Font.AllUppercase : Font.MixedCase
                    color: copilotService.commandMode === "turbo" ? style.w.colWarning
                        : style.iris ? style.w.colAccent : style.prism ? ColorUtils.applyAlpha(style.ink, 0.5) : style.dim
                    text: Translation.tr("mode: %1").arg(style.w.commandModeLabel.toLowerCase())
                }
            }
            IconButton { w: style.w; glyph: "delete_sweep"; tip: Translation.tr("Clear conversation"); size: Math.round(22 * style.w.scaleFactor); run: () => style.w.newConversation() }
            IconButton { w: style.w; glyph: "settings"; tip: Translation.tr("Settings"); size: Math.round(22 * style.w.scaleFactor); run: () => style.w.togglePanel("Settings") }
        }
        Rule { Layout.fillWidth: true }

        // The session.
        Flickable {
            id: log
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: width
            contentHeight: session.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            // Follows the output while it is at the bottom.
            property bool pinned: true
            onMovementEnded: log.pinned = log.contentY >= log.contentHeight - log.height - 4
            onContentHeightChanged: if (log.pinned) log.contentY = Math.max(0, log.contentHeight - log.height)

            ColumnLayout {
                id: session
                width: log.width
                spacing: Math.round((style.w.designed ? 8 : 6) * style.w.scaleFactor)

                Line {
                    visible: style.w.conversationEmpty
                    color: style.faint
                    text: Translation.tr("# Ask anything, or type a command. Answers appear here.")
                }
                Repeater {
                    model: style.w.pastTurns
                    delegate: Block {
                        id: turn
                        required property var modelData
                        past: true
                        Line { text: "❯ " + turn.modelData.q; color: style.prism ? style.ink : style.w.colAccent; font.weight: style.prism ? Font.DemiBold : Font.Normal }
                        Line { text: style.plain(turn.modelData.a); color: style.ink }
                    }
                }
                Block {
                    visible: style.w.hasLiveTurn
                    Line { text: "❯ " + copilotService.lastQuestion; color: style.prism ? style.ink : style.w.colAccent; font.weight: style.prism ? Font.DemiBold : Font.Normal }
                    Line {
                        visible: copilotService.reasoningText.length > 0 && copilotService.showReasoningText
                        color: style.faint
                        text: copilotService.reasoningText.split("\n").map(l => "# " + l).join("\n")
                    }
                    WaitingLabel {
                        visible: style.w.awaitingAnswer
                        w: style.w
                        family: style.mono
                        pixelSize: Math.round(style.w.typeMeta * style.w.scaleFactor)
                    }
                    Line {
                        visible: !style.w.awaitingAnswer
                        text: style.plain(copilotService.lastAnswer) + (copilotService.isGenerating ? " ▌" : "")
                        color: style.ink
                    }
                }
                CommandNotices { w: style.w; Layout.fillWidth: true }
            }
        }

        Rule { Layout.fillWidth: true }

        // The prompt. iRiS: a tonal pill with the send key; Prism: the line it is typed on.
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: style.iris ? Math.round(40 * style.k) : promptRow.implicitHeight + (style.prism ? Math.round(8 * style.k) : 0)
            radius: height / 2
            color: style.iris ? ColorUtils.applyAlpha(style.ink, 0.06) : "transparent"
            Rectangle {
                visible: style.prism
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1
                color: ColorUtils.applyAlpha(style.ink, 0.16)
            }
            RowLayout {
                id: promptRow
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: style.iris ? parent.verticalCenter : undefined
                anchors.top: style.iris ? undefined : parent.top
                anchors.leftMargin: style.iris ? Math.round(14 * style.k) : 0
                anchors.rightMargin: style.iris ? Math.round(3 * style.k) : 0
                spacing: Math.round(6 * style.w.scaleFactor)
                Text {
                    font.family: style.mono
                    font.pixelSize: style.size
                    font.weight: style.iris ? Font.Bold : Font.Normal
                    color: copilotService.isGenerating ? style.w.colThinking : style.prism ? ColorUtils.applyAlpha(style.ink, 0.5) : style.w.colAccent
                    text: copilotService.isGenerating ? "…" : "❯"
                }
                PromptField {
                    id: field
                    w: style.w
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(24 * style.w.scaleFactor)
                    family: style.mono
                    pixelSize: style.size
                    placeholder: Translation.tr("type a question or a command")
                }
                Text {
                    visible: copilotService.isGenerating && !style.iris
                    font.family: style.mono
                    font.pixelSize: style.size
                    color: stopHover.hovered ? style.w.colError : style.dim
                    text: "^C"
                    HoverHandler { id: stopHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: copilotService.stopGeneration() }
                }
                SendKey {
                    visible: style.iris
                    w: style.w
                    ready: !field.empty
                    send: () => field.submit()
                }
            }
        }
    }
}
