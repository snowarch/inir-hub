pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import ".."

// Spotlight: a search bar. No card around it: a field floating on the wallpaper and, under it, the answer and
// the quick prompts as a list of results. Each bar wears the plate colour the person chose for the widget.
// iRiS: a soft pill to search in, the answer on a card tinted with the accent beside a round badge, the quick
// prompts behind badges; Prism: a quiet pill, then bare results on the slab, the answer under a line of light.
Item {
    id: style
    required property var w
    readonly property var copilotService: w.copilotService
    // How the shared pages (settings, models, backends, quick prompts) dress in this style.
    readonly property var skin: ({ family: style.w.effectiveFontFamily, round: 1.0, caps: false, prefix: "" })
    readonly property color ink: style.w.surfaceInk
    readonly property real k: style.w.scaleFactor
    readonly property color plate: Qt.alpha(style.w.widgetPlateColor, Math.max(0.86, style.w.widgetPlateColor.a))
    readonly property real gap: Math.round(8 * style.k)
    readonly property bool answering: copilotService.lastAnswer.length > 0 || copilotService.isGenerating
    readonly property bool iris: style.w.designIris
    readonly property bool prism: style.w.designPrism

    // On a face the plate is already there: the cards go, the results lie on it.
    component Bar: Rectangle {
        radius: style.iris ? Math.round(20 * style.k) : style.w.radiusCard
        color: style.w.designed ? "transparent" : style.plate
        border.width: style.w.designed ? 0 : 1
        border.color: ColorUtils.applyAlpha(style.ink, 0.10)
    }

    // The search bar.
    Bar {
        id: bar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: Math.round((style.w.designed ? 46 : 50) * style.k)
        radius: style.w.designed ? height / 2 : style.w.radiusCard
        color: style.w.designed ? ColorUtils.applyAlpha(style.ink, field.field.activeFocus ? 0.11 : style.iris ? 0.07 : 0.09) : style.plate
        border.color: field.field.activeFocus ? ColorUtils.applyAlpha(style.w.colAccent, 0.6) : ColorUtils.applyAlpha(style.ink, 0.10)

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Math.round(16 * style.k)
            anchors.rightMargin: Math.round(8 * style.k)
            spacing: Math.round(10 * style.k)
            MaterialSymbol {
                id: searchGlyph
                text: copilotService.isGenerating ? "progress_activity" : "search"
                iconSize: Math.round(20 * style.k)
                color: style.w.colAccent
                RotationAnimation on rotation {
                    running: copilotService.isGenerating && !style.w.animationDisabled
                    from: 0; to: 360; duration: 1000; loops: Animation.Infinite
                    onRunningChanged: if (!running) searchGlyph.rotation = 0
                }
            }
            PromptField {
                id: field
                w: style.w
                Layout.fillWidth: true
                Layout.fillHeight: true
                pixelSize: Math.round(style.w.typeTitle * 0.9 * style.k)
                placeholder: Translation.tr("Ask anything")
                weight: style.prism ? Font.DemiBold : Font.Normal
            }
            Rectangle {
                visible: !field.empty && !copilotService.isGenerating
                Layout.preferredHeight: Math.round(20 * style.k)
                Layout.preferredWidth: enterHint.implicitWidth + Math.round(12 * style.k)
                radius: Math.round(5 * style.k)
                color: "transparent"
                border.width: 1
                border.color: ColorUtils.applyAlpha(style.ink, 0.22)
                StyledText {
                    id: enterHint
                    anchors.centerIn: parent
                    text: Translation.tr("Enter")
                    font.pixelSize: Math.round(style.w.typeFootnote * style.k)
                    color: ColorUtils.applyAlpha(style.ink, 0.6)
                }
            }
            IconButton {
                visible: copilotService.isGenerating
                w: style.w; glyph: "stop"; tip: Translation.tr("Stop"); tint: style.w.colError; on: true
                run: () => copilotService.stopGeneration()
            }
            IconButton { w: style.w; glyph: "tune"; tip: Translation.tr("Settings"); run: () => style.w.togglePanel("Settings") }
        }
    }

    // The results.
    Bar {
        id: results
        // The answer is the lit result: its card tinted in the accent from edge to edge. Prism leaves it bare.
        color: style.prism ? "transparent" : style.iris ? ColorUtils.applyAlpha(style.w.colAccent, 0.13)
            : Qt.tint(style.plate, ColorUtils.applyAlpha(style.w.colAccent, 0.14))
        border.width: style.w.designed ? 0 : 1
        border.color: ColorUtils.applyAlpha(style.w.colAccent, 0.35)
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: bar.bottom
        anchors.topMargin: style.gap
        height: Math.min(list.implicitHeight + 2 * style.gap,
            style.height - bar.height - style.gap - (more.visible ? more.height + style.gap : 0))
        visible: style.answering || copilotService.pendingConfirmation !== null

        Beam {
            visible: style.prism && style.answering
            w: style.w
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.topMargin: style.gap
        }
        Flickable {
            id: scroller
            anchors.fill: parent
            anchors.margins: style.gap
            anchors.leftMargin: style.prism ? Math.round(4 * style.k) : style.gap
            clip: true
            contentWidth: width
            contentHeight: list.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: list
                width: scroller.width
                spacing: Math.round(2 * style.k)

                // The answer: the first result, lit in the accent.
                Rectangle {
                    visible: style.answering
                    Layout.fillWidth: true
                    implicitHeight: answerRow.implicitHeight + Math.round(16 * style.k)
                    color: "transparent"
                    RowLayout {
                        id: answerRow
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.margins: Math.round(10 * style.k)
                        spacing: Math.round(10 * style.k)
                        MaterialSymbol {
                            visible: !style.w.designed
                            Layout.alignment: Qt.AlignTop
                            text: "auto_awesome"
                            iconSize: Math.round(16 * style.k)
                            color: style.w.colAccent
                        }
                        Badge {
                            visible: style.iris
                            Layout.alignment: Qt.AlignTop
                            w: style.w
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: Math.round(2 * style.k)
                            StyledText {
                                Layout.fillWidth: true
                                Layout.bottomMargin: style.prism ? Math.round(4 * style.k) : 0
                                text: copilotService.lastQuestion
                                font.pixelSize: Math.round((style.prism ? style.w.typeTitle : style.w.typeFootnote) * style.k)
                                font.weight: style.prism ? Font.Bold : style.iris ? Font.DemiBold : Font.Normal
                                color: style.prism ? style.ink : style.iris ? style.w.colAccent : ColorUtils.applyAlpha(style.ink, 0.55)
                                elide: Text.ElideRight
                                wrapMode: style.prism ? Text.Wrap : Text.NoWrap
                                maximumLineCount: style.prism ? 2 : 1
                            }
                            WaitingLabel { visible: style.w.awaitingAnswer; w: style.w }
                            AnswerText {
                                visible: !style.w.awaitingAnswer
                                Layout.fillWidth: true
                                w: style.w
                                markdownText: copilotService.lastAnswer
                            }
                        }
                        IconButton {
                            Layout.alignment: Qt.AlignTop
                            visible: copilotService.lastAnswer.length > 0 && !copilotService.isGenerating
                            w: style.w; glyph: "content_copy"; tip: Translation.tr("Copy"); size: Math.round(22 * style.k)
                            run: () => copilotService.copyToClipboard(copilotService.lastAnswer)
                        }
                    }
                }

                CommandNotices { w: style.w; Layout.fillWidth: true }

            }
        }
    }

    // The quick prompts and who answers: their own card, on the plain plate, under the answer.
    Bar {
        id: more
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: results.visible ? results.bottom : bar.bottom
        anchors.topMargin: style.gap
        height: moreList.implicitHeight + 2 * style.gap
        visible: suggestions.count > 0

        ColumnLayout {
            id: moreList
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: style.gap
            spacing: Math.round(2 * style.k)

            // The quick prompts, as the next results: one tap applies it to the next question.
            StyledText {
                visible: suggestions.count > 0 && !style.prism
                Layout.fillWidth: true
                leftPadding: Math.round((style.iris ? 4 : 10) * style.k)
                text: Translation.tr("Quick prompts")
                font.pixelSize: Math.round(style.w.typeFootnote * style.k)
                font.weight: style.iris ? Font.DemiBold : Font.Normal
                color: style.iris ? style.w.colAccent : ColorUtils.applyAlpha(style.ink, 0.5)
            }
            Caps {
                visible: suggestions.count > 0 && style.prism
                Layout.fillWidth: true
                Layout.bottomMargin: Math.round(2 * style.k)
                w: style.w
                text: Translation.tr("Quick prompts")
            }
            Repeater {
                id: suggestions
                model: copilotService.quickPromptsSorted
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    readonly property bool chosen: copilotService.selectedQuickPromptId === row.modelData.id
                    Layout.fillWidth: true
                    implicitHeight: Math.round((style.w.designed ? 34 : 30) * style.k)
                    radius: style.iris ? height / 2 : style.w.radiusControl
                    color: row.chosen ? ColorUtils.applyAlpha(style.w.colAccent, style.prism ? 0 : 0.14)
                        : rowHover.hovered && !style.prism ? ColorUtils.applyAlpha(style.ink, 0.07) : "transparent"
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round((style.prism ? 0 : style.iris ? 4 : 10) * style.k)
                        anchors.rightMargin: Math.round((style.prism ? 0 : 10) * style.k)
                        spacing: Math.round(10 * style.k)
                        MaterialSymbol {
                            visible: !style.w.designed
                            text: row.modelData.icon || "chevron_right"
                            iconSize: Math.round(15 * style.k)
                            color: row.chosen ? style.w.colAccent : ColorUtils.applyAlpha(style.ink, 0.6)
                        }
                        Badge {
                            visible: style.iris
                            w: style.w
                            size: Math.round(26 * style.k)
                            glyph: row.modelData.icon || "chat_bubble"
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: row.modelData.label || ""
                            font.pixelSize: Math.round(style.w.typeMeta * style.k)
                            font.weight: style.prism ? Font.DemiBold : Font.Normal
                            color: row.chosen ? style.w.colAccent : style.ink
                            elide: Text.ElideRight
                        }
                        MaterialSymbol {
                            visible: row.chosen || style.prism
                            text: row.chosen ? "check" : "chevron_right"
                            iconSize: Math.round(15 * style.k)
                            color: row.chosen ? style.w.colAccent : ColorUtils.applyAlpha(style.ink, 0.4)
                        }
                    }
                    HoverHandler { id: rowHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: copilotService.toggleQuickPrompt(row.modelData.id) }
                }
            }

            // Who answers: a quiet line that opens the models.
            StyledText {
                Layout.fillWidth: true
                Layout.topMargin: Math.round(4 * style.k)
                leftPadding: Math.round((style.prism ? 0 : style.iris ? 4 : 10) * style.k)
                text: Translation.tr("via %1").arg(style.w.modelLabel)
                font.pixelSize: Math.round(style.w.typeFootnote * style.k)
                color: viaHover.hovered ? style.w.colAccent : ColorUtils.applyAlpha(style.ink, 0.45)
                elide: Text.ElideRight
                HoverHandler { id: viaHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: style.w.togglePanel("ModelSelector") }
            }
        }
    }
}
