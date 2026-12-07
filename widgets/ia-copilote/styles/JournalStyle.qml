pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import ".."

// Journal: an editorial page. A masthead (the widget's name, the date) over a rule; the question as the
// headline, the answer as the article with its lead set larger; earlier questions as "previously"; the next
// question written on the foot line. iRiS: a bold headline in the design's type, the byline in a pill of the accent,
// a round badge before the lead, the earlier questions on a tonal card; Prism: a heavy tight headline, spaced
// capitals, the article under a line of light, the earlier questions numbered.
Item {
    id: style
    required property var w
    readonly property var copilotService: w.copilotService
    // How the shared pages (settings, models, backends, quick prompts) dress in this style.
    readonly property var skin: ({ family: style.serif, round: 0.0, caps: true, prefix: "" })
    readonly property color ink: style.w.surfaceInk
    readonly property real k: style.w.scaleFactor
    readonly property bool iris: style.w.designIris
    readonly property bool prism: style.w.designPrism
    // The page's type: a serif when the system has one; on a designed face, the design's own type.
    readonly property string serif: style.w.designed ? style.w.effectiveFontFamily : "serif"
    readonly property color rule: ColorUtils.applyAlpha(style.ink, 0.16)

    ColumnLayout {
        anchors.fill: parent
        spacing: Math.round(8 * style.k)

        // Masthead.
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(8 * style.k)
            StyledText {
                text: style.w.widgetTitle.toUpperCase()
                font.pixelSize: Math.round(style.w.typeFootnote * style.k)
                font.letterSpacing: Math.round(1.6 * style.k)
                font.weight: Font.DemiBold
                color: style.ink
            }
            Item { Layout.fillWidth: true }
            StyledText {
                text: new Date().toLocaleDateString(Qt.locale(), "ddd d MMM").toUpperCase()
                font.pixelSize: Math.round(style.w.typeFootnote * style.k)
                font.letterSpacing: Math.round(1.2 * style.k)
                color: ColorUtils.applyAlpha(style.ink, 0.5)
            }
            IconButton { w: style.w; glyph: "settings"; tip: Translation.tr("Settings"); size: Math.round(22 * style.k); run: () => style.w.togglePanel("Settings") }
        }
        Rectangle { visible: !style.w.designed; Layout.fillWidth: true; implicitHeight: Math.max(2, Math.round(2 * style.k)); color: style.ink }

        // The page.
        Flickable {
            id: page
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: width
            contentHeight: article.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: article
                width: page.width
                spacing: Math.round(8 * style.k)

                // Front page with nothing written yet.
                StyledText {
                    visible: style.w.conversationEmpty
                    Layout.fillWidth: true
                    Layout.topMargin: Math.round(10 * style.k)
                    text: Translation.tr("Today's question?")
                    font.family: style.serif
                    font.pixelSize: Math.round(style.w.typeTitle * 1.35 * style.k)
                    font.weight: Font.Bold
                    color: style.ink
                    wrapMode: Text.Wrap
                }
                StyledText {
                    visible: style.w.conversationEmpty
                    Layout.fillWidth: true
                    text: Translation.tr("Write it on the line below: the answer is set here as an article.")
                    font.family: style.serif
                    font.italic: true
                    font.pixelSize: Math.round(style.w.typeLabel * style.k)
                    color: ColorUtils.applyAlpha(style.ink, 0.6)
                    wrapMode: Text.Wrap
                }

                // Headline: the question.
                StyledText {
                    visible: style.w.hasLiveTurn
                    Layout.fillWidth: true
                    Layout.topMargin: Math.round(4 * style.k)
                    text: copilotService.lastQuestion
                    font.family: style.serif
                    font.pixelSize: Math.round(style.w.typeTitle * (style.prism ? 1.55 : style.iris ? 1.35 : 1.25) * style.k)
                    font.weight: Font.Bold
                    font.letterSpacing: style.w.designed ? -Math.round((style.prism ? 0.6 : 0.4) * style.k * 10) / 10 : 0
                    lineHeight: style.prism ? 1.0 : 1.05
                    color: style.ink
                    wrapMode: Text.Wrap
                    maximumLineCount: 4
                    elide: Text.ElideRight
                }
                // Byline: in iRiS a pill of the accent, in Prism spaced capitals.
                Rectangle {
                    visible: style.w.hasLiveTurn
                    Layout.fillWidth: !style.iris
                    Layout.maximumWidth: article.width
                    implicitWidth: byline.implicitWidth + (style.iris ? Math.round(20 * style.k) : 0)
                    implicitHeight: byline.implicitHeight + (style.iris ? Math.round(6 * style.k) : 0)
                    radius: height / 2
                    color: style.iris ? ColorUtils.applyAlpha(style.w.colAccent, 0.16) : "transparent"
                    StyledText {
                        id: byline
                        anchors.verticalCenter: parent.verticalCenter
                        x: style.iris ? Math.round(10 * style.k) : 0
                        width: Math.min(implicitWidth, parent.width - 2 * x)
                        text: (copilotService.isGenerating ? Translation.tr("Being written by %1") : Translation.tr("By %1")).arg(style.w.modelLabel)
                        font.family: style.w.designed ? style.w.effectiveFontFamily : Appearance.font.family.main
                        font.pixelSize: Math.round(style.w.typeFootnote * (style.prism ? 0.9 : 1) * style.k)
                        font.letterSpacing: Math.round((style.prism ? 1.6 : style.iris ? 0 : 0.6) * style.k)
                        font.weight: style.w.designed ? Font.DemiBold : Font.Normal
                        font.capitalization: style.prism ? Font.AllUppercase : Font.MixedCase
                        color: style.prism ? ColorUtils.applyAlpha(style.ink, 0.5) : style.w.colAccent
                        elide: Text.ElideRight
                    }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: style.w.togglePanel("ModelSelector") }
                }
                // The article: the lead, the rest, or the wait. Prism lights it with a line down its side.
                Item {
                    Layout.fillWidth: true
                    implicitHeight: articleBody.implicitHeight
                    Beam {
                        visible: style.prism && style.w.hasLiveTurn
                        w: style.w
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                    }
                    ColumnLayout {
                        id: articleBody
                        x: style.prism ? Math.round(12 * style.k) : 0
                        width: parent.width - x
                        spacing: Math.round(8 * style.k)
                        // The lead: the answer's first paragraph, larger, the initial in the accent.
                        RowLayout {
                            visible: lead.first.length > 0
                            Layout.fillWidth: true
                            spacing: Math.round(10 * style.k)
                            Badge {
                                visible: style.iris
                                Layout.alignment: Qt.AlignTop
                                w: style.w
                                size: Math.round(32 * style.k)
                            }
                            StyledText {
                                id: lead
                                readonly property string first: {
                                    const t = copilotService.lastAnswer.trim()
                                    if (t.length === 0 || t.startsWith("#") || t.startsWith("```") || t.startsWith("-") || t.startsWith("|")) return ""
                                    const cut = t.indexOf("\n\n")
                                    return cut > 0 ? t.slice(0, cut) : t
                                }
                                Layout.fillWidth: true
                                textFormat: Text.StyledText
                                text: (style.w.designed ? lead.first.charAt(0).replace(/&/g, "&amp;").replace(/</g, "&lt;")
                                    : "<font color=\"" + style.w.colAccent + "\"><b>" + lead.first.charAt(0).replace(/&/g, "&amp;").replace(/</g, "&lt;") + "</b></font>")
                                    + lead.first.slice(1).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/\*\*([^*]+)\*\*/g, "<b>$1</b>")
                                font.family: style.serif
                                font.pixelSize: Math.round(style.w.typeLabel * 1.15 * style.k)
                                lineHeight: 1.12
                                color: style.ink
                                wrapMode: Text.Wrap
                            }
                        }
                        // The rest of the article.
                        AnswerText {
                            Layout.fillWidth: true
                            w: style.w
                            readonly property string rest: lead.first.length > 0 ? copilotService.lastAnswer.trim().slice(lead.first.length).trim()
                                : copilotService.lastAnswer
                            visible: rest.length > 0
                            markdownText: rest
                            fontFamily: style.serif
                        }
                        WaitingLabel {
                            visible: style.w.awaitingAnswer
                            w: style.w
                            family: style.serif
                            italic: !style.w.designed
                            pixelSize: Math.round(style.w.typeLabel * 1.1 * style.k)
                        }
                    }
                }
                CommandNotices { w: style.w; Layout.fillWidth: true }

                // Previously: the earlier questions, newest first. iRiS sets them on a tonal card; Prism numbers them.
                Rectangle {
                    visible: style.w.pastTurns.length > 0
                    Layout.fillWidth: true
                    Layout.topMargin: Math.round(6 * style.k)
                    readonly property real pad: style.iris ? Math.round(12 * style.k) : 0
                    implicitHeight: previously.implicitHeight + 2 * pad
                    radius: Math.round(16 * style.k)
                    color: style.iris ? ColorUtils.applyAlpha(style.ink, 0.05) : "transparent"
                    ColumnLayout {
                        id: previously
                        x: parent.pad
                        y: parent.pad
                        width: parent.width - 2 * parent.pad
                        spacing: Math.round((style.iris ? 6 : 8) * style.k)
                        Rectangle { visible: !style.iris; Layout.fillWidth: true; implicitHeight: 1; color: style.rule }
                        StyledText {
                            text: Translation.tr("PREVIOUSLY")
                            font.family: style.w.designed ? style.w.effectiveFontFamily : Appearance.font.family.main
                            font.pixelSize: Math.round(style.w.typeFootnote * style.k)
                            font.letterSpacing: Math.round(1.4 * style.k)
                            font.weight: style.w.designed ? Font.DemiBold : Font.Normal
                            color: style.iris ? style.w.colAccent : ColorUtils.applyAlpha(style.ink, 0.5)
                        }
                        Repeater {
                            model: style.w.pastTurns.slice(-4).reverse()
                            delegate: StyledText {
                                required property var modelData
                                required property int index
                                Layout.fillWidth: true
                                textFormat: Text.StyledText
                                text: (style.prism ? "<font color=\"" + ColorUtils.applyAlpha(style.ink, 0.4) + "\">" + String(index + 1).padStart(2, "0") + "</font>&nbsp;&nbsp;" : "— ")
                                    + modelData.q.replace(/&/g, "&amp;").replace(/</g, "&lt;")
                                font.family: style.serif
                                font.pixelSize: Math.round(style.w.typeMeta * style.k)
                                font.weight: style.prism ? Font.DemiBold : Font.Normal
                                color: ColorUtils.applyAlpha(style.ink, 0.75)
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }
        }

        // Foot: the next question on a rule. iRiS writes it in a tonal pill, Prism on its line; both with the send key.
        Rectangle { visible: !style.w.designed; Layout.fillWidth: true; implicitHeight: 1; color: style.rule }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: style.iris ? Math.round(40 * style.k) : footRow.implicitHeight + (style.prism ? Math.round(6 * style.k) : 0)
            radius: height / 2
            color: style.iris ? ColorUtils.applyAlpha(style.ink, 0.06) : "transparent"
            Rectangle {
                visible: style.prism
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1
                color: field.field.activeFocus ? ColorUtils.applyAlpha(style.w.colAccent, 0.7) : ColorUtils.applyAlpha(style.ink, 0.16)
            }
            RowLayout {
                id: footRow
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: style.iris ? parent.verticalCenter : undefined
                anchors.top: style.iris ? undefined : parent.top
                anchors.leftMargin: style.iris ? Math.round(14 * style.k) : 0
                anchors.rightMargin: style.iris ? Math.round(3 * style.k) : 0
                spacing: Math.round(8 * style.k)
                PromptField {
                    id: field
                    w: style.w
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round((style.w.designed ? 30 : 26) * style.k)
                    family: style.serif
                    pixelSize: Math.round(style.w.typeLabel * style.k)
                    italic: field.empty && !style.w.designed
                    placeholder: style.w.conversationEmpty ? Translation.tr("Ask your question…") : Translation.tr("Ask another question…")
                }
                SendKey {
                    visible: style.w.designed
                    w: style.w
                    ready: !field.empty
                    send: () => field.submit()
                }
                StyledText {
                    visible: !style.w.designed
                    text: copilotService.isGenerating ? Translation.tr("Stop") : "→"
                    font.pixelSize: Math.round(style.w.typeLabel * style.k)
                    font.weight: Font.DemiBold
                    color: copilotService.isGenerating ? style.w.colError : (field.empty ? ColorUtils.applyAlpha(style.ink, 0.35) : style.w.colAccent)
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: copilotService.isGenerating ? copilotService.stopGeneration() : field.submit() }
                }
            }
        }
    }
}
