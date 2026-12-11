pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import ".."

// Instrument: a dashboard, in the spirit of the native iNstrument faces. A top line (state, model), three gauges
// (tokens per second, context, first token), the answer under a small label and a ruled prompt. iRiS: three rings
// of the accent, the answer on a tonal card; Prism: large figures over curves in the accent, spaced capitals.
Item {
    id: style
    required property var w
    readonly property var copilotService: w.copilotService
    // How the shared pages (settings, models, backends, quick prompts) dress in this style.
    readonly property var skin: ({ family: style.mono, round: 0.25, caps: true, prefix: "" })
    readonly property color ink: style.w.surfaceInk
    readonly property real k: style.w.scaleFactor
    readonly property string mono: Appearance.font.family.monospace
    readonly property color faint: ColorUtils.applyAlpha(style.ink, 0.45)
    readonly property color rule: ColorUtils.applyAlpha(style.ink, 0.14)
    readonly property bool iris: style.w.designIris
    readonly property bool prism: style.w.designPrism
    // The labels' type: mono capitals, or the design's own type.
    readonly property string labelFamily: style.w.designed ? style.w.effectiveFontFamily : style.mono
    // "SPEED" as iRiS writes it: "Speed".
    function sentence(t: string): string { return t.length > 0 ? t.charAt(0) + t.slice(1).toLowerCase() : t }

    // Prism's curves: the speed sampled while the agent writes, the context and the first token once per answer.
    property var speedHistory: []
    property var contextHistory: []
    property var firstTokenHistory: []
    function keep(list: var, value: real, most: int): var { return list.concat([value]).slice(-most) }
    Timer {
        interval: 400
        repeat: true
        running: style.prism && copilotService.isGenerating && style.visible
        onTriggered: style.speedHistory = style.keep(style.speedHistory, copilotService.tokensPerSecond, 40)
    }
    Connections {
        target: copilotService
        enabled: style.prism
        function onIsGeneratingChanged(): void {
            if (copilotService.isGenerating) return
            style.contextHistory = style.keep(style.contextHistory, style.w.contextUsed, 12)
            if (style.w.firstTokenSeconds >= 0) style.firstTokenHistory = style.keep(style.firstTokenHistory, style.w.firstTokenSeconds, 12)
        }
    }

    component Label: StyledText {
        font.family: style.labelFamily
        font.pixelSize: Math.round(style.w.typeFootnote * (style.prism ? 0.9 : 0.92) * style.k)
        font.letterSpacing: style.iris ? 0 : Math.round((style.prism ? 1.6 : 1.2) * style.k)
        font.weight: style.w.designed ? Font.DemiBold : Font.Normal
        color: style.faint
    }
    component Gauge: ColumnLayout {
        id: gauge
        property string value: "—"
        property string unit: ""
        property string label: ""
        property real fill: 0
        property bool live: false
        // Prism: the curve under the figure, and the first gauge set larger.
        property var history: []
        property bool lead: false
        // The three share the row: Prism gives the first a larger part.
        readonly property real share: style.prism ? (gauge.lead ? 1.3 : 1) / 3.3 : 1 / 3
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.preferredWidth: Math.max(0, gauges.width - 2 * gauges.spacing) * gauge.share
        spacing: Math.round(3 * style.k)
        onFillChanged: ring.requestPaint()
        onHistoryChanged: curve.requestPaint()

        // iRiS: a ring of the accent, the figure inside, the name under it.
        Item {
            visible: style.iris
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: Math.round(72 * style.k)
            implicitHeight: implicitWidth
            Canvas {
                id: ring
                anchors.fill: parent
                readonly property color track: ColorUtils.applyAlpha(style.ink, 0.10)
                readonly property color lit: gauge.live ? style.w.colAccent : ColorUtils.applyAlpha(style.w.colAccent, 0.85)
                onTrackChanged: requestPaint()
                onLitChanged: requestPaint()
                onPaint: {
                    const ctx = getContext("2d")
                    ctx.reset()
                    const line = Math.max(3, Math.round(5 * style.k))
                    const r = width / 2 - line / 2
                    ctx.lineWidth = line
                    ctx.lineCap = "round"
                    ctx.strokeStyle = ring.track
                    ctx.beginPath(); ctx.arc(width / 2, height / 2, r, 0, 2 * Math.PI); ctx.stroke()
                    if (gauge.fill <= 0) return
                    ctx.strokeStyle = ring.lit
                    ctx.beginPath(); ctx.arc(width / 2, height / 2, r, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * Math.min(1, gauge.fill)); ctx.stroke()
                }
            }
            ColumnLayout {
                anchors.centerIn: parent
                spacing: 0
                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: gauge.value
                    font.family: style.labelFamily
                    font.pixelSize: Math.round(style.w.typeTitle * 1.05 * style.k)
                    font.weight: Font.Bold
                    color: style.ink
                }
                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: gauge.unit
                    font.family: style.labelFamily
                    font.pixelSize: Math.round(style.w.typeFootnote * 0.85 * style.k)
                    font.weight: Font.DemiBold
                    color: style.faint
                }
            }
        }
        StyledText {
            visible: style.iris
            Layout.alignment: Qt.AlignHCenter
            text: style.sentence(gauge.label)
            font.family: style.labelFamily
            font.pixelSize: Math.round(style.w.typeFootnote * style.k)
            font.weight: Font.DemiBold
            color: style.w.colAccent
        }

        // Prism: a large figure, its name in spaced capitals, the curve in the accent.
        RowLayout {
            visible: style.prism
            spacing: Math.round(2 * style.k)
            StyledText {
                text: gauge.value
                font.family: style.labelFamily
                font.pixelSize: Math.round(style.w.typeTitle * (gauge.lead ? 2.1 : 1.35) * style.k)
                font.weight: Font.DemiBold
                font.letterSpacing: -Math.round(0.8 * style.k * 10) / 10
                color: style.ink
            }
            StyledText {
                Layout.alignment: Qt.AlignBottom
                Layout.bottomMargin: Math.round(3 * style.k)
                text: gauge.unit
                font.family: style.labelFamily
                font.pixelSize: Math.round(style.w.typeFootnote * style.k)
                font.weight: Font.DemiBold
                color: style.faint
            }
        }
        Label { visible: style.prism; text: gauge.label }
        Canvas {
            id: curve
            visible: style.prism
            Layout.fillWidth: true
            implicitHeight: Math.round(24 * style.k)
            readonly property color lit: style.w.colAccent
            readonly property color quiet: ColorUtils.applyAlpha(style.ink, 0.18)
            onLitChanged: requestPaint()
            onWidthChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()
                const points = gauge.history
                const line = Math.max(1.2, 1.6 * style.k)
                ctx.lineWidth = line
                ctx.lineJoin = "round"
                if (points.length < 2) {
                    ctx.strokeStyle = curve.quiet
                    ctx.beginPath(); ctx.moveTo(0, height - line); ctx.lineTo(width, height - line); ctx.stroke()
                    return
                }
                const top = Math.max.apply(null, points) || 1
                ctx.strokeStyle = curve.lit
                ctx.beginPath()
                for (let i = 0; i < points.length; i++) {
                    const x = width * i / (points.length - 1)
                    const y = height - line - (height - 2 * line) * Math.max(0, points[i]) / top
                    if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y)
                }
                ctx.stroke()
            }
        }

        RowLayout {
            visible: !style.w.designed
            spacing: Math.round(6 * style.k)
            Rectangle {
                Layout.preferredHeight: reading.implicitHeight
                implicitWidth: Math.max(2, Math.round(2 * style.k))
                color: gauge.live ? style.w.colAccent : style.rule
            }
            ColumnLayout {
                id: reading
                spacing: 0
                RowLayout {
                    spacing: Math.round(2 * style.k)
                    StyledText {
                        text: gauge.value
                        font.family: style.w.widgetNumbersFamily
                        font.pixelSize: Math.round(style.w.typeTitle * 1.15 * style.k)
                        font.weight: Font.DemiBold
                        color: style.ink
                    }
                    StyledText {
                        Layout.alignment: Qt.AlignBottom
                        Layout.bottomMargin: Math.round(3 * style.k)
                        text: gauge.unit
                        font.pixelSize: Math.round(style.w.typeFootnote * style.k)
                        color: style.faint
                    }
                }
                Label { text: gauge.label }
            }
        }
        // The scale: a row of ticks, lit up to the value.
        Item {
            visible: !style.w.designed
            Layout.fillWidth: true
            implicitHeight: Math.round(6 * style.k)
            Row {
                anchors.fill: parent
                spacing: Math.round(3 * style.k)
                Repeater {
                    model: Math.max(1, Math.floor(parent.width / Math.round(5 * style.k)))
                    Rectangle {
                        required property int index
                        width: Math.max(1, Math.round(2 * style.k))
                        height: parent.height
                        radius: width / 2
                        color: (index + 0.5) / Math.max(1, Math.floor(parent.width / Math.round(5 * style.k))) <= gauge.fill
                            ? style.w.colAccent : style.rule
                    }
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Math.round(10 * style.k)

        // Top line.
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(8 * style.k)
            // iRiS sets the state in a tonal pill of its colour.
            Rectangle {
                readonly property color tone: copilotService.serverOnline ? (copilotService.isReasoning ? style.w.colThinking : style.w.colAccent) : style.w.colError
                implicitWidth: stateText.implicitWidth + (style.iris ? Math.round(18 * style.k) : 0)
                implicitHeight: stateText.implicitHeight + (style.iris ? Math.round(6 * style.k) : 0)
                radius: height / 2
                color: style.iris ? ColorUtils.applyAlpha(tone, 0.16) : "transparent"
                Label {
                    id: stateText
                    anchors.centerIn: parent
                    readonly property string said: (copilotService.isGenerating ? (copilotService.isReasoning ? Translation.tr("THINKING") : Translation.tr("WRITING"))
                        : copilotService.serverOnline ? Translation.tr("ONLINE") : Translation.tr("OFFLINE"))
                    text: (copilotService.serverOnline ? "● " : "○ ") + (style.iris ? style.sentence(said) : said)
                    color: parent.tone
                }
            }
            Label {
                text: style.iris ? style.w.commandModeLabel : style.w.commandModeLabel.toUpperCase()
                color: copilotService.commandMode === "turbo" ? style.w.colWarning : style.faint
            }
            Item { Layout.fillWidth: true }
            Label {
                Layout.maximumWidth: style.width * 0.45
                text: style.iris ? style.w.modelLabel : style.w.modelLabel.toUpperCase()
                elide: Text.ElideRight
                color: modelHover.hovered ? style.w.colAccent : style.faint
                HoverHandler { id: modelHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: style.w.togglePanel("ModelSelector") }
            }
            IconButton { w: style.w; glyph: "settings"; tip: Translation.tr("Settings"); size: Math.round(22 * style.k); run: () => style.w.togglePanel("Settings") }
        }

        // Gauges.
        RowLayout {
            id: gauges
            Layout.fillWidth: true
            Layout.fillHeight: false
            spacing: Math.round((style.prism ? 16 : 12) * style.k)
            Gauge {
                lead: true
                history: style.speedHistory
                live: copilotService.isGenerating
                value: copilotService.tokensPerSecond > 0 ? String(Math.round(copilotService.tokensPerSecond)) : "—"
                unit: "t/s"
                label: Translation.tr("SPEED")
                fill: Math.min(1, copilotService.tokensPerSecond / 100)
            }
            Gauge {
                value: style.w.contextUsed >= 1000 ? (style.w.contextUsed / 1000).toFixed(1) + "k" : String(style.w.contextUsed)
                unit: "/ " + Math.round(copilotService.activeContextLength / 1000) + "k"
                label: Translation.tr("CONTEXT ≈")
                history: style.contextHistory
                fill: Math.min(1, style.w.contextUsed / Math.max(1, copilotService.activeContextLength))
            }
            Gauge {
                value: style.w.firstTokenSeconds >= 0 ? style.w.firstTokenSeconds.toFixed(1) : "—"
                unit: "s"
                label: Translation.tr("1ST TOKEN")
                history: style.firstTokenHistory
                fill: style.w.firstTokenSeconds >= 0 ? Math.min(1, style.w.firstTokenSeconds / 10) : 0
            }
        }

        Rectangle { visible: !style.w.designed; Layout.fillWidth: true; implicitHeight: 1; color: style.rule }

        // The answer.
        RowLayout {
            Layout.fillWidth: true
            Label {
                readonly property string said: style.w.conversationEmpty ? Translation.tr("READY") : Translation.tr("ANSWER")
                text: style.iris ? style.sentence(said) : said
                color: style.iris ? style.w.colAccent : style.faint
            }
            Item { Layout.fillWidth: true }
            IconButton {
                visible: copilotService.lastAnswer.length > 0 && !copilotService.isGenerating
                w: style.w; glyph: "content_copy"; tip: Translation.tr("Copy"); size: Math.round(20 * style.k)
                run: () => copilotService.copyToClipboard(copilotService.lastAnswer)
            }
            IconButton {
                visible: !style.w.conversationEmpty
                w: style.w; glyph: "delete_sweep"; tip: Translation.tr("Clear conversation"); size: Math.round(20 * style.k)
                run: () => style.w.newConversation()
            }
        }
        // On a tonal card in iRiS, under a line of light in Prism.
        Rectangle {
            id: answerCard
            readonly property real padX: style.iris ? Math.round(12 * style.k) : 0
            readonly property real padY: style.iris ? Math.round(10 * style.k) : 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Math.round(18 * style.k)
            color: style.iris ? ColorUtils.applyAlpha(style.ink, 0.05) : "transparent"
            Beam {
                visible: style.prism && copilotService.lastAnswer.length > 0
                w: style.w
                anchors.left: parent.left
                anchors.top: parent.top
                height: Math.min(parent.height, answerColumn.implicitHeight)
            }
            Flickable {
                id: answer
                anchors.fill: parent
                anchors.leftMargin: style.prism ? Math.round(12 * style.k) : answerCard.padX
                anchors.rightMargin: answerCard.padX
                anchors.topMargin: answerCard.padY
                anchors.bottomMargin: answerCard.padY
                clip: true
                contentWidth: width
                contentHeight: answerColumn.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                onContentHeightChanged: if (copilotService.isGenerating) contentY = Math.max(0, contentHeight - height)
                ColumnLayout {
                    id: answerColumn
                    width: answer.width
                    spacing: Math.round(6 * style.k)
                    StyledText {
                        visible: copilotService.lastQuestion.length > 0
                        Layout.fillWidth: true
                        text: "› " + copilotService.lastQuestion
                        font.family: style.mono
                        font.pixelSize: Math.round(style.w.typeFootnote * style.k)
                        color: style.faint
                        elide: Text.ElideRight
                    }
                    AnswerText {
                        Layout.fillWidth: true
                        w: style.w
                        visible: copilotService.lastAnswer.length > 0
                        markdownText: copilotService.lastAnswer
                    }
                    WaitingLabel {
                        visible: style.w.awaitingAnswer
                        w: style.w
                        family: style.mono
                        pixelSize: Math.round(style.w.typeMeta * style.k)
                    }
                    CommandNotices { w: style.w; Layout.fillWidth: true }
                }
            }
        }

        // Prompt.
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Math.round((style.w.designed ? 40 : 32) * style.k)
            radius: style.iris ? height / 2 : style.prism ? 0 : style.w.radiusChip
            color: style.iris ? ColorUtils.applyAlpha(style.ink, 0.06) : "transparent"
            border.width: style.w.designed ? 0 : 1
            border.color: field.field.activeFocus ? ColorUtils.applyAlpha(style.w.colAccent, 0.7) : style.rule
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
                anchors.leftMargin: style.prism ? 0 : Math.round((style.iris ? 14 : 10) * style.k)
                anchors.rightMargin: style.prism ? 0 : Math.round((style.iris ? 3 : 4) * style.k)
                anchors.bottomMargin: style.prism ? Math.round(4 * style.k) : 0
                spacing: Math.round(8 * style.k)
                StyledText {
                    text: "›"
                    font.family: style.mono
                    font.pixelSize: Math.round(style.w.typeLabel * style.k)
                    color: style.prism ? style.faint : style.w.colAccent
                }
                PromptField {
                    id: field
                    w: style.w
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    family: style.mono
                    pixelSize: Math.round(style.w.typeMeta * style.k)
                    placeholder: Translation.tr("Question…")
                }
                SendKey {
                    visible: style.w.designed
                    w: style.w
                    ready: !field.empty
                    send: () => field.submit()
                }
                IconButton {
                    visible: !style.w.designed
                    w: style.w
                    glyph: copilotService.isGenerating ? "stop" : "arrow_upward"
                    tip: copilotService.isGenerating ? Translation.tr("Stop") : Translation.tr("Send")
                    on: copilotService.isGenerating || !field.empty
                    tint: copilotService.isGenerating ? style.w.colError : style.w.colAccent
                    size: Math.round(24 * style.k)
                    run: () => copilotService.isGenerating ? copilotService.stopGeneration() : field.submit()
                }
            }
        }
    }
}
