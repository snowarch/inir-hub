pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import ".."

// Orbe: a voice assistant. The network gathered into a sphere in the accent colour, turning faster with the
// tokens; under it the question, small, and the answer, large; a pill to ask the next one. iRiS: the sphere in
// rings of the accent, the answer on a tonal card; Prism: a small smoked lens beside the question set as a bold
// heading, the answer on the left under a line of light.
Item {
    id: style
    required property var w
    readonly property var copilotService: w.copilotService
    // How the shared pages (settings, models, backends, quick prompts) dress in this style.
    readonly property var skin: ({ family: style.w.effectiveFontFamily, round: 1.0, caps: false, prefix: "" })
    readonly property color ink: style.w.surfaceInk
    readonly property real k: style.w.scaleFactor
    readonly property bool busy: style.w.widgetBusy || copilotService.isGenerating
    readonly property bool iris: style.w.designIris
    readonly property bool prism: style.w.designPrism
    // A short answer is said large; a long one reads at body size.
    function burst(): void { orb.triggerBurst() }
    readonly property bool shortAnswer: copilotService.lastAnswer.length > 0 && copilotService.lastAnswer.length <= 160
        && !copilotService.lastAnswer.includes("```")

    // Top: the model, quiet, and the settings.
    RowLayout {
        id: top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Math.round(6 * style.k)
        Item { visible: !style.prism; Layout.preferredWidth: settingsButton.implicitWidth }
        Item {
            Layout.fillWidth: true
            implicitHeight: Math.max(modelText.implicitHeight, modelPill.height)
            // iRiS: the model in a tonal pill of the accent.
            Rectangle {
                id: modelPill
                visible: style.iris
                anchors.centerIn: parent
                width: Math.min(parent.width, modelText.implicitWidth + Math.round(20 * style.k))
                height: modelText.implicitHeight + Math.round(6 * style.k)
                radius: height / 2
                color: ColorUtils.applyAlpha(copilotService.serverOnline ? style.w.colAccent : style.w.colError, 0.16)
            }
            StyledText {
                id: modelText
                visible: !style.prism
                anchors.centerIn: parent
                width: Math.min(parent.width - (style.iris ? Math.round(20 * style.k) : 0), implicitWidth)
                horizontalAlignment: Text.AlignHCenter
                text: (copilotService.serverOnline ? "● " : "○ ") + style.w.modelLabel
                font.pixelSize: Math.round(style.w.typeFootnote * style.k)
                font.weight: style.iris ? Font.DemiBold : Font.Normal
                color: style.iris ? (copilotService.serverOnline ? style.w.colAccent : style.w.colError)
                    : modelHover.hovered ? style.w.colAccent : ColorUtils.applyAlpha(style.ink, 0.55)
                elide: Text.ElideMiddle
            }
            Caps {
                visible: style.prism
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                w: style.w
                text: (copilotService.serverOnline ? "● " : "○ ") + style.w.modelLabel
                color: modelHover.hovered ? style.w.colAccent : ColorUtils.applyAlpha(style.ink, 0.5)
            }
            HoverHandler { id: modelHover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: style.w.togglePanel("ModelSelector") }
        }
        IconButton { id: settingsButton; w: style.w; glyph: "settings"; tip: Translation.tr("Settings"); size: Math.round(24 * style.k); run: () => style.w.togglePanel("Settings") }
    }

    // The orb: it fills what the words leave, never larger than half the widget.
    Item {
        id: orbBox
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: top.bottom
        anchors.bottom: words.top
        anchors.bottomMargin: Math.round(6 * style.k)
        readonly property real side: style.prism ? Math.min(Math.round(96 * style.k), Math.max(Math.round(56 * style.k), height))
            : Math.max(Math.round(70 * style.k), Math.min(width, height, style.height * 0.5))

        // iRiS: rings of the accent around the sphere.
        Repeater {
            model: style.iris ? [1.16, 1.0] : []
            Rectangle {
                required property real modelData
                required property int index
                anchors.centerIn: orb
                width: orb.width * modelData
                height: width
                radius: width / 2
                color: ColorUtils.applyAlpha(style.w.colAccent, index === 0 ? 0.04 : 0.07)
            }
        }
        // Prism: the sphere in a smoked lens.
        Rectangle {
            visible: style.prism
            anchors.centerIn: orb
            width: orb.width
            height: width
            radius: width / 2
            color: ColorUtils.applyAlpha(style.ink, 0.05)
            border.width: 1
            border.color: ColorUtils.applyAlpha(style.ink, 0.09)
        }
        // Prism: the question beside the lens, as a bold heading.
        StyledText {
            visible: style.prism && copilotService.lastQuestion.length > 0
            anchors.left: orb.right
            anchors.leftMargin: Math.round(14 * style.k)
            anchors.right: parent.right
            anchors.verticalCenter: orb.verticalCenter
            text: copilotService.lastQuestion
            font.pixelSize: Math.round(style.w.typeTitle * style.k)
            font.weight: Font.Bold
            lineHeight: 1.1
            color: style.ink
            wrapMode: Text.Wrap
            maximumLineCount: 3
            elide: Text.ElideRight
        }

        // A soft glow behind the sphere, breathing while the model works.
        Rectangle {
            anchors.centerIn: orb
            width: orb.width * 0.62
            height: width
            radius: width / 2
            color: ColorUtils.applyAlpha(style.w.colAccent, style.busy ? 0.16 : 0.08)
            scale: style.busy ? glow.value : 1
            QtObject { id: glow; property real value: 1 }
            SequentialAnimation {
                running: style.busy && !style.w.animationDisabled
                loops: Animation.Infinite
                NumberAnimation { target: glow; property: "value"; to: 1.12; duration: 1600; easing.type: Easing.InOutSine }
                NumberAnimation { target: glow; property: "value"; to: 1.0; duration: 1600; easing.type: Easing.InOutSine }
            }
        }
        NeuralField {
            id: orb
            anchors.verticalCenter: parent.verticalCenter
            anchors.horizontalCenter: style.prism ? undefined : parent.horizontalCenter
            anchors.left: style.prism ? parent.left : undefined
            width: orbBox.side
            height: orbBox.side
            mode: "orb"
            aiState: style.w.aiState === "collapsed" ? "frozen" : style.w.aiState
            activity: Math.max(0.25, style.w.activityFactor)
            assemble: style.w.assemble
            birthRings: style.w.birthRings
            birthPulse: style.w.birthPulse
            birthActive: style.w.birthAnimActive
            deathActive: style.w.deathAnimActive
            connecting: copilotService.isGenerating && copilotService.lastAnswer.length === 0 && copilotService.reasoningText.length === 0
            streaming: (style.w.aiState === "thinking" || style.w.aiState === "generating") && !connecting
            tokensPerSecond: copilotService.isExternalGenerating && !copilotService.isGenerating ? 22 : copilotService.tokensPerSecond
            // At rest the sphere holds still (one frame, no cost); it turns only while the model works.
            running: !style.w.animationDisabled && style.visible && style.w.neuralActive
            nodeCount: Math.max(24, Math.min(96, Math.round(Number(style.w._readConfigKey("nodeCount") ?? 36))))
            scaleFactor: style.k
            cornerRadius: width / 2
            nodeColor: style.w.colAccent
            edgeColor: style.w.colEdge
            thinkColor: style.w.colThinking
            sparkColor: style.ink
            opacity: style.w.alive ? 1 : 0.45
            Component.onCompleted: orb.repaint()
            onWidthChanged: orb.repaint()
        }
        Connections {
            target: style.w
            function onColAccentChanged(): void { orb.repaint() }
        }
    }

    // The words: the question in quotes, then the answer.
    ColumnLayout {
        id: words
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: pill.top
        anchors.bottomMargin: Math.round(10 * style.k)
        spacing: Math.round(4 * style.k)
        height: Math.min(implicitHeight, style.height * 0.5)

        StyledText {
            Layout.fillWidth: true
            visible: style.w.conversationEmpty
            horizontalAlignment: style.prism ? Text.AlignLeft : Text.AlignHCenter
            text: style.w.alive ? Translation.tr("Ask me anything") : Translation.tr("No model loaded")
            font.pixelSize: Math.round(style.w.typeTitle * style.k)
            font.family: style.w.widgetTitleFamily
            font.weight: Font.DemiBold
            color: style.ink
        }
        StyledText {
            Layout.fillWidth: true
            visible: copilotService.lastQuestion.length > 0 && !style.prism
            horizontalAlignment: Text.AlignHCenter
            text: "« " + copilotService.lastQuestion + " »"
            font.pixelSize: Math.round(style.w.typeMeta * style.k)
            font.weight: style.iris ? Font.DemiBold : Font.Normal
            color: style.iris ? style.w.colAccent : ColorUtils.applyAlpha(style.ink, 0.55)
            elide: Text.ElideRight
            maximumLineCount: 2
            wrapMode: Text.Wrap
        }
        StyledText {
            Layout.fillWidth: true
            visible: style.shortAnswer
            horizontalAlignment: style.prism ? Text.AlignLeft : Text.AlignHCenter
            text: copilotService.lastAnswer
            font.pixelSize: Math.round(style.w.typeTitle * style.k)
            font.family: style.w.widgetTitleFamily
            font.weight: Font.DemiBold
            color: style.ink
            wrapMode: Text.Wrap
        }
        // A long answer: on a tonal card in iRiS, under a line of light in Prism.
        Rectangle {
            id: answerCard
            readonly property real padX: style.iris ? Math.round(12 * style.k) : 0
            readonly property real padLeft: style.prism ? Math.round(12 * style.k) : answerCard.padX
            readonly property real padY: style.iris ? Math.round(10 * style.k) : 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(longText.implicitHeight, style.height * 0.42) + 2 * answerCard.padY
            visible: !style.shortAnswer && copilotService.lastAnswer.length > 0
            radius: Math.round(18 * style.k)
            color: style.iris ? ColorUtils.applyAlpha(style.ink, 0.05) : "transparent"
            Beam {
                visible: style.prism
                w: style.w
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
            }
            Flickable {
                id: longAnswer
                anchors.fill: parent
                anchors.leftMargin: answerCard.padLeft
                anchors.rightMargin: answerCard.padX
                anchors.topMargin: answerCard.padY
                anchors.bottomMargin: answerCard.padY
                clip: true
                contentWidth: width
                contentHeight: longText.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                onContentHeightChanged: if (copilotService.isGenerating) contentY = Math.max(0, contentHeight - height)
                AnswerText {
                    id: longText
                    w: style.w
                    width: longAnswer.width
                    markdownText: copilotService.lastAnswer
                }
            }
        }
        WaitingLabel {
            Layout.alignment: style.prism ? Qt.AlignLeft : Qt.AlignHCenter
            visible: style.w.awaitingAnswer
            w: style.w
            family: style.w.widgetTitleFamily
            pixelSize: Math.round(style.w.typeTitle * style.k)
        }
        CommandNotices { w: style.w; Layout.fillWidth: true }
    }

    // The pill.
    Rectangle {
        id: pill
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Math.round((style.w.designed ? 40 : 38) * style.k)
        radius: style.prism ? 0 : height / 2
        color: style.prism ? "transparent" : ColorUtils.applyAlpha(style.ink, style.iris ? 0.06 : 0.07)
        border.width: style.w.designed ? 0 : 1
        border.color: ColorUtils.applyAlpha(field.field.activeFocus ? style.w.colAccent : style.ink, field.field.activeFocus ? 0.55 : 0.12)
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
            anchors.rightMargin: style.prism ? 0 : Math.round((style.iris ? 3 : 6) * style.k)
            anchors.bottomMargin: style.prism ? Math.round(4 * style.k) : 0
            spacing: Math.round(8 * style.k)
            PromptField {
                id: field
                w: style.w
                Layout.fillWidth: true
                Layout.fillHeight: true
                placeholder: Translation.tr("Ask something…")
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
                color: copilotService.isGenerating ? ColorUtils.applyAlpha(style.w.colError, 0.85)
                    : field.empty ? ColorUtils.applyAlpha(style.ink, 0.10) : style.w.colAccent
                MaterialSymbol {
                    anchors.centerIn: parent
                    text: copilotService.isGenerating ? "stop" : "arrow_upward"
                    iconSize: Math.round(16 * style.k)
                    color: copilotService.isGenerating || !field.empty
                        ? ColorUtils.ensureReadable(Appearance.colors.colOnPrimary, copilotService.isGenerating ? style.w.colError : style.w.colAccent, 4.5)
                        : ColorUtils.applyAlpha(style.ink, 0.5)
                }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: copilotService.isGenerating ? copilotService.stopGeneration() : field.submit() }
            }
        }
    }
}
