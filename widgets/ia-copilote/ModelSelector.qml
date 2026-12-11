pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.shared.background.widgets

// The model picker (LM Studio style): loaded and available models, context length, load and unload.
Rectangle {
    // The widget it belongs to (colours, type, sizes, state).
    required property var w
    readonly property var copilotService: w.copilotService
    id: modelSelectorOverlay
    visible: w.showModelSelector
    radius: (Math.round(w.radiusCard * w.scaleFactor)) * w.pageRound
    color: "transparent"
    border.width: 0
    z: 50
    clip: true

    property string candidateModel: copilotService.currentModel || (copilotService.availableModels.length > 0 ? copilotService.availableModels[0] : "")
    property int candidateContext: copilotService.activeContextLength || 4096

    Connections {
        target: w
        function onShowModelSelectorChanged() {
            if (w.showModelSelector) {
                modelSelectorOverlay.candidateModel = copilotService.currentModel || (copilotService.availableModels.length > 0 ? copilotService.availableModels[0] : "")
                modelSelectorOverlay.candidateContext = copilotService.activeContextLength || 4096
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.round(8 * w.scaleFactor)
        spacing: Math.round(6 * w.scaleFactor)

        // 1. Header: the widget already writes the page title and its close button.
        RowLayout {
            visible: false
            Layout.fillWidth: true
            spacing: 6
            MaterialSymbol { text: "smart_toy"; iconSize: 15; color: w.colAccent }
            StyledText {
                font.family: w.pageFamily
                text: Translation.tr("Model Selection & Loading")
                font.weight: Font.Bold
                font.pixelSize: Math.round(w.fontSmallerPx * 0.88 * w.scaleFactor)
                color: w.surfaceInk
            }
            Item { Layout.fillWidth: true }
            Rectangle {
                implicitWidth: 22
                implicitHeight: 22
                radius: (w.radiusChip) * w.pageRound
                color: ColorUtils.applyAlpha(w.surfaceInk, closeMshHov.hovered ? 0.22 : 0.08)
                MaterialSymbol { anchors.centerIn: parent; text: "close"; iconSize: 13; color: w.surfaceInk }
                HoverHandler { id: closeMshHov; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    gesturePolicy: TapHandler.WithinBounds
                    onTapped: w.showModelSelector = false
                }
            }
        }


        // 2. STEP 1: List of available models (Flickable)
        StyledText {
            font.family: w.pageFamily
            text: Translation.tr("1. Choose a model:")
            font.pixelSize: w.typeFootnote
            font.weight: Font.DemiBold
            color: ColorUtils.applyAlpha(w.surfaceInk, 0.7)
        }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: modelListCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; implicitWidth: 4 }

            ColumnLayout {
                id: modelListCol
                width: parent.width
                spacing: Math.round(4 * w.scaleFactor)

                Repeater {
                    model: copilotService.availableModels
                    delegate: Rectangle {
                        id: modelRowItem
                        required property string modelData
                        Layout.fillWidth: true
                        implicitHeight: Math.round(36 * w.scaleFactor)
                        radius: (w.radiusControl) * w.pageRound
                        readonly property bool isSelected: modelSelectorOverlay.candidateModel === modelData
                        readonly property bool isLoaded: copilotService.isModelLoaded(modelData)
                        color: isSelected
                            ? ColorUtils.applyAlpha(w.colAccent, 0.20)
                            : ColorUtils.applyAlpha(w.surfaceInk, rowHov.hovered ? 0.10 : 0.04)
                        border.width: isSelected ? 1.5 : 1
                        border.color: isSelected ? w.colAccent : ColorUtils.applyAlpha(w.surfaceInk, 0.12)

                        HoverHandler { id: rowHov; cursorShape: Qt.PointingHandCursor }

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 6
                            spacing: 6

                            // Selection click area (Radio + Name)
                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                RowLayout {
                                    anchors.fill: parent
                                    spacing: 6

                                    MaterialSymbol {
                                        text: modelRowItem.isSelected ? "radio_button_checked" : "radio_button_unchecked"
                                        iconSize: 15
                                        color: modelRowItem.isSelected ? w.colAccent : ColorUtils.applyAlpha(w.surfaceInk, 0.4)
                                    }

                                    StyledText {
                                        font.family: w.pageFamily
                                        Layout.fillWidth: true
                                        text: copilotService.formatModelName(modelRowItem.modelData)
                                        font.weight: modelRowItem.isSelected ? Font.Bold : Font.Normal
                                        font.pixelSize: w.typeLabel
                                        color: modelRowItem.isSelected ? w.colAccent : w.surfaceInk
                                        elide: Text.ElideRight
                                    }
                                }

                                TapHandler {
                                    gesturePolicy: TapHandler.WithinBounds
                                    onTapped: {
                                        modelSelectorOverlay.candidateModel = modelRowItem.modelData
                                    }
                                }
                            }

                            // Status dot
                            Rectangle {
                                implicitHeight: 18
                                implicitWidth: statusPillTxt.implicitWidth + 8
                                radius: (w.radiusChip) * w.pageRound
                                color: modelRowItem.isLoaded
                                    ? ColorUtils.applyAlpha(w.colSuccess, 0.18)
                                    : ColorUtils.applyAlpha(w.surfaceInk, 0.08)
                                border.width: 1
                                border.color: modelRowItem.isLoaded
                                    ? ColorUtils.applyAlpha(w.colSuccess, 0.4)
                                    : ColorUtils.applyAlpha(w.surfaceInk, 0.15)

                                StyledText {
                                    font.family: w.pageFamily
                                    id: statusPillTxt
                                    anchors.centerIn: parent
                                    text: modelRowItem.isLoaded ? Translation.tr("Loaded") : Translation.tr("Not loaded")
                                    font.pixelSize: Math.round(w.typeFootnote * 0.92)
                                    font.weight: Font.DemiBold
                                    color: modelRowItem.isLoaded ? w.colSuccess : ColorUtils.applyAlpha(w.surfaceInk, 0.6)
                                }
                            }

                            // Unload button (ONLY IF THE MODEL IS LOADED!)
                            Rectangle {
                                visible: modelRowItem.isLoaded && (copilotService.activeBackendType === "lmstudio" || copilotService.activeBackendType === "ollama")
                                implicitWidth: unloadRow.implicitWidth + 8
                                implicitHeight: 20
                                radius: (w.radiusChip) * w.pageRound
                                color: ColorUtils.applyAlpha(w.colError, unlHov.hovered ? 0.3 : 0.15)
                                border.width: 1
                                border.color: ColorUtils.applyAlpha(w.colError, 0.4)

                                RowLayout {
                                    id: unloadRow
                                    anchors.centerIn: parent
                                    spacing: 4
                                    MaterialSymbol { text: "eject"; iconSize: 11; color: w.colError }
                                    StyledText { text: Translation.tr("Unload"); font.pixelSize: w.typeFootnote; color: w.colError }
                                }
                                HoverHandler { id: unlHov; cursorShape: Qt.PointingHandCursor }
                                TapHandler {
                                    gesturePolicy: TapHandler.WithinBounds
                                    onTapped: {
                                        copilotService.unloadModel(modelRowItem.modelData)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // 3. STEP 2: Context selection bar (adapted to candidateModel)
        Rectangle {
            visible: copilotService.supportsContextLength
            Layout.fillWidth: true
            implicitHeight: visible ? (ctxBarCol.implicitHeight + Math.round(10 * w.scaleFactor)) : 0
            radius: (w.radiusControl) * w.pageRound
            color: ColorUtils.applyAlpha(w.surfaceInk, 0.06)
            border.width: 1
            border.color: ColorUtils.applyAlpha(w.surfaceInk, 0.15)

            ColumnLayout {
                id: ctxBarCol
                anchors.fill: parent
                anchors.margins: Math.round(6 * w.scaleFactor)
                spacing: Math.round(4 * w.scaleFactor)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    MaterialSymbol { text: "tune"; iconSize: 13; color: w.colAccent }
                    StyledText {
                        font.family: w.pageFamily
                        text: Translation.tr("2. Context for %1:").arg(copilotService.formatModelName(modelSelectorOverlay.candidateModel))
                        font.weight: Font.DemiBold
                        font.pixelSize: w.typeMeta
                        color: w.surfaceInk
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }

                // Context steps (scalable according to the max capacity of candidateModel)
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 3

                    Repeater {
                        model: copilotService.getContextOptionsForModel(modelSelectorOverlay.candidateModel)
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool isCurrent: modelSelectorOverlay.candidateContext === modelData.value
                            Layout.fillWidth: true
                            implicitHeight: 20
                            radius: (w.radiusChip) * w.pageRound
                            color: isCurrent ? ColorUtils.applyAlpha(w.colAccent, 0.3) : ColorUtils.applyAlpha(w.surfaceInk, 0.08)
                            border.width: isCurrent ? 1 : 0
                            border.color: w.colAccent

                            StyledText {
                                font.family: w.pageFamily
                                anchors.centerIn: parent
                                text: modelData.label
                                font.pixelSize: Math.round(w.typeFootnote * 0.92)
                                font.weight: isCurrent ? Font.Bold : Font.Normal
                                color: isCurrent ? w.colAccent : w.surfaceInk
                            }
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                            TapHandler {
                                gesturePolicy: TapHandler.WithinBounds
                                onTapped: {
                                    modelSelectorOverlay.candidateContext = modelData.value
                                }
                            }
                        }
                    }
                }
            }
        }

        // 4. STEP 3: Action / Validation Buttons
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            // Cancel / Close button: the widget's own close button does it.
            Rectangle {
                visible: false
                implicitWidth: Math.round(70 * w.scaleFactor)
                implicitHeight: Math.round(28 * w.scaleFactor)
                radius: (w.radiusChip) * w.pageRound
                color: ColorUtils.applyAlpha(w.surfaceInk, cancelHov.hovered ? 0.18 : 0.08)
                StyledText {
                    font.family: w.pageFamily
                    anchors.centerIn: parent
                    text: Translation.tr("Close")
                    font.pixelSize: w.typeMeta
                    color: w.surfaceInk
                }
                HoverHandler { id: cancelHov; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    gesturePolicy: TapHandler.WithinBounds
                    onTapped: w.showModelSelector = false
                }
            }

            // Primary button: Apply & Load
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: Math.round(28 * w.scaleFactor)
                radius: (w.radiusChip) * w.pageRound
                color: ColorUtils.applyAlpha(w.colAccent, applyHov.hovered ? 0.35 : 0.22)
                border.width: 1
                border.color: w.colAccent

                RowLayout {
                    anchors.centerIn: parent
                    // Never wider than the button: a long model name ends in "…".
                    width: Math.min(implicitWidth, parent.width - Math.round(16 * w.scaleFactor))
                    spacing: 4
                    MaterialSymbol {
                        text: copilotService.isLoadingModel ? "hourglass_top" : "bolt"
                        iconSize: 13
                        color: w.colAccent
                    }
                    StyledText {
                        font.family: w.pageFamily
                        text: copilotService.isLoadingModel
                            ? Translation.tr("Loading model…")
                            : (!copilotService.supportsContextLength || copilotService.isModelLoaded(modelSelectorOverlay.candidateModel)
                                ? Translation.tr("Select (%1)").arg(copilotService.formatModelName(modelSelectorOverlay.candidateModel))
                                : Translation.tr("⚡ Apply & Load (%1K tokens)").arg(Math.round(modelSelectorOverlay.candidateContext / 1024)))
                        font.weight: Font.Bold
                        font.pixelSize: w.typeMeta
                        color: w.colAccent
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                    }
                }
                HoverHandler { id: applyHov; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    gesturePolicy: TapHandler.WithinBounds
                    onTapped: {
                        if (!copilotService.supportsContextLength) {
                            copilotService.currentModel = modelSelectorOverlay.candidateModel
                        } else if (copilotService.isModelLoaded(modelSelectorOverlay.candidateModel)
                            && copilotService.loadedContextOf(modelSelectorOverlay.candidateModel) === modelSelectorOverlay.candidateContext) {
                            copilotService.currentModel = modelSelectorOverlay.candidateModel
                            copilotService.activeContextLength = modelSelectorOverlay.candidateContext
                        } else {
                            copilotService.loadModel(modelSelectorOverlay.candidateModel, modelSelectorOverlay.candidateContext)
                        }
                        w.showModelSelector = false
                    }
                }
            }
        }
    }
}
