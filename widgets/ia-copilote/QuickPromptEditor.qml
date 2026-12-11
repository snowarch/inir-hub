pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

Rectangle {
    id: root

    signal closed()

    property var copilotService: null
    property color surfaceInk: Appearance.colors.colText
    property color colAccent: Appearance.colors.colPrimary
    property color colError: Appearance.colors.colError
    property real scaleFactor: 1.0
    property int fontSmallerPx: Appearance.font?.pixelSize?.smaller || 11
    // The style's look, from the widget: its family and how round its corners are.
    property string pageFamily: Appearance.font.family.main
    property real pageRound: 1
    property color overlayBackground: (Appearance.inirEverywhere && Appearance.inir?.colLayer2) ? Appearance.inir.colLayer2 : (Appearance.colors.colLayer2)

    color: root.overlayBackground
    border.width: 0
    radius: (Math.round(8 * root.scaleFactor)) * root.pageRound
    clip: true

    property bool isFormOpen: false
    property bool isEditing: false
    property string formId: ""
    property string formLabel: ""
    property string formPrompt: ""
    property string formIcon: "chat_bubble"

    function openAddForm(): void {
        formId = ""
        formLabel = ""
        formPrompt = ""
        formIcon = "chat_bubble"
        isEditing = false
        isFormOpen = true
    }

    function openEditForm(qp: var): void {
        if (!qp) return
        formId = qp.id || ""
        formLabel = qp.label || ""
        formPrompt = qp.prompt || ""
        formIcon = qp.icon || "chat_bubble"
        isEditing = true
        isFormOpen = true
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.round(10 * root.scaleFactor)
        spacing: Math.round(8 * root.scaleFactor)

        // Header
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            MaterialSymbol {
                visible: root.isFormOpen
                text: "bolt"
                iconSize: Math.round(16 * root.scaleFactor)
                color: root.colAccent
            }

            StyledText {
                font.family: root.pageFamily
                visible: root.isFormOpen
                text: root.isFormOpen
                    ? (root.isEditing ? Translation.tr("Edit Quick Prompt") : Translation.tr("Add Quick Prompt"))
                    : Translation.tr("Quick Prompts Management")
                font.weight: Font.Bold
                font.pixelSize: Math.round(root.fontSmallerPx * 0.95 * root.scaleFactor)
                color: root.surfaceInk
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                visible: root.isFormOpen
                implicitWidth: Math.round(22 * root.scaleFactor)
                implicitHeight: Math.round(22 * root.scaleFactor)
                radius: (4) * root.pageRound
                color: ColorUtils.applyAlpha(root.surfaceInk, closeHover.hovered ? 0.25 : 0.08)
                MaterialSymbol {
                    anchors.centerIn: parent
                    text: "close"
                    iconSize: 13
                    color: root.surfaceInk
                }
                HoverHandler { id: closeHover; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    onTapped: {
                        if (root.isFormOpen) root.isFormOpen = false
                        else root.closed()
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: ColorUtils.applyAlpha(root.surfaceInk, 0.12)
        }

        // VIEW 1: EDIT / ADD FORM
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.isFormOpen
            spacing: Math.round(6 * root.scaleFactor)

            // Label
            StyledText {
                font.family: root.pageFamily
                text: Translation.tr("Button title (e.g. Summarize, Translate, Explain):")
                font.pixelSize: Appearance.font.pixelSize.smallest
                color: ColorUtils.applyAlpha(root.surfaceInk, 0.8)
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: Math.round(26 * root.scaleFactor)
                radius: (4) * root.pageRound
                color: ColorUtils.applyAlpha(root.surfaceInk, 0.06)
                border.width: 1
                border.color: ColorUtils.applyAlpha(root.surfaceInk, 0.2)
                TextInput {
                    font.family: root.pageFamily
                    anchors.fill: parent
                    anchors.margins: 4
                    text: root.formLabel
                    color: root.surfaceInk
                    font.pixelSize: Math.round(Appearance.font.pixelSize.smallest * 1.1)
                    verticalAlignment: TextInput.AlignVCenter
                    onTextChanged: root.formLabel = text
                }
            }

            // MaterialSymbol icon
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                StyledText {
                    font.family: root.pageFamily
                    text: Translation.tr("Material Symbol Icon:")
                    font.pixelSize: Appearance.font.pixelSize.smallest
                    color: ColorUtils.applyAlpha(root.surfaceInk, 0.8)
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(26 * root.scaleFactor)
                    radius: (4) * root.pageRound
                    color: ColorUtils.applyAlpha(root.surfaceInk, 0.06)
                    border.width: 1
                    border.color: ColorUtils.applyAlpha(root.surfaceInk, 0.2)
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 4
                        spacing: 4
                        MaterialSymbol {
                            text: root.formIcon || "chat_bubble"
                            iconSize: 14
                            color: root.colAccent
                        }
                        TextInput {
                            font.family: root.pageFamily
                            Layout.fillWidth: true
                            text: root.formIcon
                            color: root.surfaceInk
                            font.pixelSize: Math.round(Appearance.font.pixelSize.smallest * 1.1)
                            verticalAlignment: TextInput.AlignVCenter
                            onTextChanged: root.formIcon = text
                        }
                    }
                }

                // Visual Material Symbols icon picker
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3

                    StyledText {
                        font.family: root.pageFamily
                        text: Translation.tr("Recommended icons (click to select):")
                        font.pixelSize: Math.round(Appearance.font.pixelSize.smallest * 0.9)
                        color: ColorUtils.applyAlpha(root.surfaceInk, 0.6)
                    }

                    Flickable {
                        Layout.fillWidth: true
                        implicitHeight: 28
                        contentWidth: iconPresetRow.implicitWidth
                        contentHeight: 28
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        RowLayout {
                            id: iconPresetRow
                            spacing: 4

                            Repeater {
                                model: [
                                    "chat_bubble", "bolt", "summarize", "translate", "edit",
                                    "code", "terminal", "search", "lightbulb", "psychology",
                                    "bug_report", "help", "auto_awesome", "history_edu", "functions",
                                    "article", "menu_book", "smart_toy", "school", "draw"
                                ]
                                delegate: Rectangle {
                                    required property string modelData
                                    readonly property bool isSelected: root.formIcon === modelData
                                    implicitWidth: 26
                                    implicitHeight: 26
                                    radius: (4) * root.pageRound
                                    color: isSelected
                                        ? ColorUtils.applyAlpha(root.colAccent, 0.35)
                                        : ColorUtils.applyAlpha(root.surfaceInk, iconHov.hovered ? 0.16 : 0.06)
                                    border.width: isSelected ? 1.5 : 1
                                    border.color: isSelected ? root.colAccent : ColorUtils.applyAlpha(root.surfaceInk, 0.15)

                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        text: modelData
                                        iconSize: 13
                                        color: isSelected ? root.colAccent : root.surfaceInk
                                    }
                                    HoverHandler { id: iconHov; cursorShape: Qt.PointingHandCursor }
                                    TapHandler { onTapped: root.formIcon = modelData }
                                }
                            }
                        }
                    }
                }
            }

            // Prompt text & character counter
            RowLayout {
                Layout.fillWidth: true
                StyledText {
                    font.family: root.pageFamily
                    text: Translation.tr("Prompt to prepend to input:")
                    font.pixelSize: Appearance.font.pixelSize.smallest
                    color: ColorUtils.applyAlpha(root.surfaceInk, 0.8)
                }
                Item { Layout.fillWidth: true }
                StyledText {
                    font.family: root.pageFamily
                    text: root.formPrompt.length + " / 2000"
                    font.pixelSize: Math.round(Appearance.font.pixelSize.smallest * 0.9)
                    color: root.formPrompt.length > 2000 ? root.colError : ColorUtils.applyAlpha(root.surfaceInk, 0.6)
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: (4) * root.pageRound
                color: ColorUtils.applyAlpha(root.surfaceInk, 0.06)
                border.width: 1
                border.color: ColorUtils.applyAlpha(root.surfaceInk, 0.2)
                Flickable {
                    anchors.fill: parent
                    anchors.margins: 4
                    contentWidth: width
                    contentHeight: promptTextEdit.implicitHeight
                    clip: true
                    TextEdit {
                        id: promptTextEdit
                        width: parent.width
                        text: root.formPrompt
                        color: root.surfaceInk
                        font.pixelSize: Appearance.font.pixelSize.smallest
                        wrapMode: Text.WordWrap
                        onTextChanged: {
                            if (text.length > 2000) {
                                text = text.slice(0, 2000)
                            }
                            root.formPrompt = text
                        }
                    }
                }
            }

            // Form actions
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(28 * root.scaleFactor)
                    radius: (4) * root.pageRound
                    color: ColorUtils.applyAlpha(root.surfaceInk, 0.1)
                    StyledText {
                        font.family: root.pageFamily
                        anchors.centerIn: parent
                        text: Translation.tr("Cancel")
                        font.pixelSize: Appearance.font.pixelSize.smallest
                        color: root.surfaceInk
                    }
                    TapHandler { onTapped: root.isFormOpen = false }
                }

                Rectangle {
                    id: btnSavePrompt
                    Layout.fillWidth: true
                    implicitHeight: Math.round(28 * root.scaleFactor)
                    radius: (4) * root.pageRound
                    readonly property bool canSave: root.formLabel.trim().length > 0 && root.formPrompt.trim().length > 0 && root.formPrompt.length <= 2000
                    color: btnSavePrompt.canSave ? ColorUtils.applyAlpha(root.colAccent, 0.3) : ColorUtils.applyAlpha(root.surfaceInk, 0.06)
                    border.width: 1
                    border.color: btnSavePrompt.canSave ? root.colAccent : "transparent"

                    StyledText {
                        font.family: root.pageFamily
                        anchors.centerIn: parent
                        text: root.isEditing ? Translation.tr("Save") : Translation.tr("Create")
                        font.weight: Font.Bold
                        font.pixelSize: Appearance.font.pixelSize.smallest
                        color: btnSavePrompt.canSave ? root.colAccent : ColorUtils.applyAlpha(root.surfaceInk, 0.4)
                    }
                    TapHandler {
                        onTapped: {
                            if (!btnSavePrompt.canSave) return
                            if (root.isEditing) {
                                root.copilotService.updateQuickPrompt(root.formId, {
                                    label: root.formLabel,
                                    prompt: root.formPrompt,
                                    icon: root.formIcon
                                })
                            } else {
                                root.copilotService.addQuickPrompt(
                                    root.formLabel,
                                    root.formPrompt,
                                    root.formIcon
                                )
                            }
                            root.isFormOpen = false
                        }
                    }
                }
            }
        }

        // VIEW 2: QUICK PROMPT LIST WITH REORDERING
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !root.isFormOpen
            spacing: Math.round(6 * root.scaleFactor)

            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: qpColList.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; implicitWidth: 4 }

                ColumnLayout {
                    id: qpColList
                    width: parent.width
                    spacing: Math.round(4 * root.scaleFactor)

                    Repeater {
                        model: root.copilotService.quickPromptsSorted
                        delegate: Rectangle {
                            id: qpRow
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            implicitHeight: Math.round(40 * root.scaleFactor)
                            radius: (6) * root.pageRound
                            color: ColorUtils.applyAlpha(root.surfaceInk, qpHover.hovered ? 0.08 : 0.04)
                            border.width: 1
                            border.color: ColorUtils.applyAlpha(root.surfaceInk, 0.12)

                            HoverHandler { id: qpHover }

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: Math.round(6 * root.scaleFactor)
                                spacing: Math.round(6 * root.scaleFactor)

                                // Move up / Move down buttons
                                ColumnLayout {
                                    spacing: 0
                                    Rectangle {
                                        implicitWidth: 16
                                        implicitHeight: 14
                                        radius: (2) * root.pageRound
                                        visible: qpRow.index > 0
                                        color: ColorUtils.applyAlpha(root.surfaceInk, upHov.hovered ? 0.22 : 0.08)
                                        MaterialSymbol { anchors.centerIn: parent; text: "arrow_upward"; iconSize: 10; color: root.surfaceInk }
                                        HoverHandler { id: upHov; cursorShape: Qt.PointingHandCursor }
                                        TapHandler {
                                            gesturePolicy: TapHandler.WithinBounds
                                            onTapped: root.copilotService.moveQuickPrompt(qpRow.modelData.id, -1)
                                        }
                                    }
                                    Rectangle {
                                        implicitWidth: 16
                                        implicitHeight: 14
                                        radius: (2) * root.pageRound
                                        visible: qpRow.index < root.copilotService.quickPromptsSorted.length - 1
                                        color: ColorUtils.applyAlpha(root.surfaceInk, dnHov.hovered ? 0.22 : 0.08)
                                        MaterialSymbol { anchors.centerIn: parent; text: "arrow_downward"; iconSize: 10; color: root.surfaceInk }
                                        HoverHandler { id: dnHov; cursorShape: Qt.PointingHandCursor }
                                        TapHandler {
                                            gesturePolicy: TapHandler.WithinBounds
                                            onTapped: root.copilotService.moveQuickPrompt(qpRow.modelData.id, 1)
                                        }
                                    }
                                }

                                MaterialSymbol {
                                    text: qpRow.modelData.icon || "chat_bubble"
                                    iconSize: 15
                                    color: root.colAccent
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    StyledText {
                                        font.family: root.pageFamily
                                        text: qpRow.modelData.label || "Prompt"
                                        font.weight: Font.DemiBold
                                        font.pixelSize: Math.round(Appearance.font.pixelSize.smallest * 1.1)
                                        color: root.surfaceInk
                                        elide: Text.ElideRight
                                    }

                                    StyledText {
                                        font.family: root.pageFamily
                                        Layout.fillWidth: true
                                        text: qpRow.modelData.prompt || ""
                                        font.pixelSize: Math.round(Appearance.font.pixelSize.smallest * 0.9)
                                        color: ColorUtils.applyAlpha(root.surfaceInk, 0.6)
                                        elide: Text.ElideRight
                                    }
                                }

                                // Edit button
                                Rectangle {
                                    implicitWidth: 22
                                    implicitHeight: 22
                                    radius: (4) * root.pageRound
                                    color: ColorUtils.applyAlpha(root.surfaceInk, edHov.hovered ? 0.22 : 0.08)
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        text: "edit"
                                        iconSize: 13
                                        color: root.surfaceInk
                                    }
                                    HoverHandler { id: edHov; cursorShape: Qt.PointingHandCursor }
                                    TapHandler {
                                        gesturePolicy: TapHandler.WithinBounds
                                        onTapped: root.openEditForm(qpRow.modelData)
                                    }
                                }

                                // Delete button
                                Rectangle {
                                    implicitWidth: 22
                                    implicitHeight: 22
                                    radius: (4) * root.pageRound
                                    color: ColorUtils.applyAlpha(root.colError, delHov.hovered ? 0.35 : 0.15)
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        text: "delete"
                                        iconSize: 13
                                        color: root.colError
                                    }
                                    HoverHandler { id: delHov; cursorShape: Qt.PointingHandCursor }
                                    TapHandler {
                                        gesturePolicy: TapHandler.WithinBounds
                                        onTapped: root.copilotService.removeQuickPrompt(qpRow.modelData.id)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Add quick prompt button
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: Math.round(28 * root.scaleFactor)
                radius: (4) * root.pageRound
                color: ColorUtils.applyAlpha(root.colAccent, addHover.hovered ? 0.3 : 0.18)
                border.width: 1
                border.color: root.colAccent

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 4
                    MaterialSymbol { text: "add"; iconSize: 14; color: root.colAccent }
                    StyledText {
                        font.family: root.pageFamily
                        text: Translation.tr("Add new quick prompt")
                        font.weight: Font.DemiBold
                        font.pixelSize: Appearance.font.pixelSize.smallest
                        color: root.colAccent
                    }
                }
                HoverHandler { id: addHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: root.openAddForm() }
            }
        }
    }
}
