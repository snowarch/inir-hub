pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

// The settings page, as iNiR's own settings read: plain rows (title, a line under it, a switch or a chevron)
// under small section titles, on the widget's plate. The host draws the page title and the close button.
Item {
    id: page
    // The widget it belongs to (colours, type, sizes, state).
    required property var w
    readonly property var copilotService: w.copilotService
    readonly property real k: w.scaleFactor
    readonly property color ink: w.surfaceInk
    readonly property color faint: ColorUtils.applyAlpha(page.ink, 0.6)
    visible: w.showSettings
    z: 60

    // The export folder: the widget's own "exportFolder" option (the edit sheet has the same row), picked with the shell's
    // folder chooser, never typed. Empty means ~/Documents/INIR-AI.
    readonly property string home: String(Quickshell.env("HOME") ?? "")
    readonly property string exportFolder: copilotService.exportFolder.length > 0 ? copilotService.exportFolder : page.home + "/Documents/INIR-AI"
    function shortPath(path: string): string {
        return page.home.length > 0 && path.startsWith(page.home) ? "~" + path.slice(page.home.length) : path
    }
    FilePickerDialog {
        id: exportPicker
        title: Translation.tr("Export folder")
        selectFolder: true
        currentFolder: "file://" + page.exportFolder
        // The widget writes only its own entry, through the shell's helper (the hub refuses Config.setNestedValue).
        onAccepted: CustomWidgets.setConfigValue("ia-copilote", "exportFolder",
            decodeURIComponent(String(exportPicker.selectedFolder).replace(/^file:\/\//, "")))
    }

    // A section's title: small, in the accent, above its rows.
    component Section: StyledText {
        Layout.fillWidth: true
        Layout.topMargin: Math.round(10 * page.k)
        Layout.bottomMargin: Math.round(2 * page.k)
        leftPadding: Math.round(4 * page.k)
        font.pixelSize: Math.round(page.w.typeFootnote * page.k)
        font.weight: Font.DemiBold
        font.letterSpacing: Math.round(0.6 * page.k)
        color: page.w.colAccent
    }

    // One setting: a glyph, a title and a line under it, and what acts on it at the right (a switch, a chevron).
    component SettingRow: Rectangle {
        id: row
        property string glyph: ""
        property string title: ""
        property string line: ""
        property color tint: page.ink
        // A tap on the whole row (links, actions); a row with a switch leaves it null and lets the switch act.
        property var run: null
        property bool chevron: false
        default property alias trailing: end.data
        Layout.fillWidth: true
        implicitHeight: Math.max(Math.round(44 * page.k), body.implicitHeight + Math.round(14 * page.k))
        radius: (page.w.radiusControl) * page.w.pageRound
        color: rowHover.hovered && row.enabled && typeof row.run === "function" ? ColorUtils.applyAlpha(page.ink, 0.07) : "transparent"
        opacity: row.enabled ? 1 : 0.45
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Math.round(6 * page.k)
            anchors.rightMargin: Math.round(6 * page.k)
            spacing: Math.round(12 * page.k)
            MaterialSymbol {
                text: row.glyph
                iconSize: Math.round(18 * page.k)
                color: row.tint === page.ink ? page.faint : row.tint
            }
            ColumnLayout {
                id: body
                Layout.fillWidth: true
                spacing: Math.round(1 * page.k)
                StyledText {
                    font.family: page.w.pageFamily
                    Layout.fillWidth: true
                    text: row.title
                    font.pixelSize: Math.round(page.w.typeLabel * page.k)
                    color: row.tint
                    elide: Text.ElideRight
                }
                StyledText {
                    font.family: page.w.pageFamily
                    visible: row.line.length > 0
                    Layout.fillWidth: true
                    text: row.line
                    font.pixelSize: Math.round(page.w.typeFootnote * page.k)
                    color: page.faint
                    wrapMode: Text.Wrap
                }
            }
            Row { id: end; spacing: Math.round(4 * page.k); Layout.alignment: Qt.AlignVCenter }
            MaterialSymbol {
                visible: row.chevron
                text: "chevron_right"
                iconSize: Math.round(18 * page.k)
                color: page.faint
            }
        }
        HoverHandler { id: rowHover; cursorShape: typeof row.run === "function" ? Qt.PointingHandCursor : Qt.ArrowCursor }
        TapHandler {
            enabled: row.enabled && typeof row.run === "function"
            onTapped: row.run()
        }
    }

    component Rule: Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: Math.round(36 * page.k)
        implicitHeight: 1
        color: ColorUtils.applyAlpha(page.ink, 0.08)
    }

    // A small segmented choice (text size, command mode).
    component Segments: RowLayout {
        id: segments
        property var items: []      // [{ id, label, glyph?, tint? }]
        property var current: null
        property var pick: null
        spacing: Math.round(2 * page.k)
        Repeater {
            model: segments.items
            delegate: Rectangle {
                id: segment
                required property var modelData
                readonly property bool on: segments.current === segment.modelData.id
                readonly property color tint: segment.modelData.tint ?? page.w.colAccent
                Layout.fillWidth: true
                implicitHeight: Math.round(28 * page.k)
                radius: (page.w.radiusChip) * page.w.pageRound
                color: segment.on ? ColorUtils.applyAlpha(segment.tint, 0.22)
                    : ColorUtils.applyAlpha(page.ink, segmentHover.hovered ? 0.12 : 0.06)
                border.width: segment.on ? 1 : 0
                border.color: ColorUtils.applyAlpha(segment.tint, 0.6)
                RowLayout {
                    anchors.centerIn: parent
                    spacing: Math.round(4 * page.k)
                    MaterialSymbol {
                        visible: (segment.modelData.glyph ?? "").length > 0
                        text: segment.modelData.glyph ?? ""
                        iconSize: Math.round(14 * page.k)
                        color: segment.on ? segment.tint : page.faint
                    }
                    StyledText {
                        font.family: page.w.pageFamily
                        text: segment.modelData.label
                        font.pixelSize: Math.round(page.w.typeMeta * page.k)
                        font.weight: segment.on ? Font.DemiBold : Font.Normal
                        color: segment.on ? segment.tint : page.ink
                    }
                }
                HoverHandler { id: segmentHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: if (typeof segments.pick === "function") segments.pick(segment.modelData.id) }
            }
        }
    }

    // A size of the widget, set live: the box follows the slider, and is kept on release.
    component SizeSlider: StyledSlider {
        id: slider
        // "width" or "height".
        property string axis: "width"
        Layout.fillWidth: true
        Layout.leftMargin: Math.round(30 * page.k)
        Layout.rightMargin: Math.round(6 * page.k)
        Layout.bottomMargin: Math.round(4 * page.k)
        enableSettingsSearch: false
        configuration: StyledSlider.Configuration.XS
        scrollable: false
        from: slider.axis === "width" ? 340 : 240
        to: slider.axis === "width" ? 900 : 800
        stepSize: 10
        value: slider.axis === "width" ? page.w.normalWidth : page.w.normalHeight
        highlightColor: page.w.colAccent
        handleColor: page.w.colAccent
        trackColor: ColorUtils.applyAlpha(page.ink, 0.14)
        dotColor: ColorUtils.applyAlpha(page.ink, 0.4)
        tooltipContent: Math.round(slider.value) + " px"
        onPressedChanged: {
            if (slider.pressed) {
                page.w.beginLiveSize()
                return
            }
            page.w.commitLiveSize()
            slider.value = Qt.binding(() => slider.axis === "width" ? page.w.normalWidth : page.w.normalHeight)
        }
        onMoved: page.w.liveSize(slider.axis === "width" ? slider.value : page.w.normalWidth,
            slider.axis === "width" ? page.w.normalHeight : slider.value)
    }

    // The confirmation asked before a command mode that runs commands.
    component Warning: Rectangle {
        id: warning
        property string title: ""
        property string text: ""
        property var accept: null
        property var cancel: null
        Layout.fillWidth: true
        implicitHeight: warningColumn.implicitHeight + Math.round(20 * page.k)
        radius: (page.w.radiusControl) * page.w.pageRound
        color: ColorUtils.applyAlpha(page.w.colWarning, 0.12)
        border.width: 1
        border.color: ColorUtils.applyAlpha(page.w.colWarning, 0.6)
        ColumnLayout {
            id: warningColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Math.round(10 * page.k)
            spacing: Math.round(6 * page.k)
            RowLayout {
                spacing: Math.round(6 * page.k)
                MaterialSymbol { text: "warning"; iconSize: Math.round(16 * page.k); color: page.w.colWarning }
                StyledText {
                    font.family: page.w.pageFamily
                    text: warning.title
                    font.pixelSize: Math.round(page.w.typeLabel * page.k)
                    font.weight: Font.DemiBold
                    color: page.w.colWarning
                }
            }
            StyledText {
                font.family: page.w.pageFamily
                Layout.fillWidth: true
                text: warning.text
                font.pixelSize: Math.round(page.w.typeFootnote * page.k)
                color: page.ink
                wrapMode: Text.Wrap
            }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: Math.round(6 * page.k)
                Repeater {
                    model: [
                        { label: Translation.tr("Cancel"), strong: false },
                        { label: Translation.tr("Enable"), strong: true }
                    ]
                    delegate: Rectangle {
                        id: choice
                        required property var modelData
                        implicitHeight: Math.round(26 * page.k)
                        implicitWidth: choiceText.implicitWidth + Math.round(22 * page.k)
                        radius: (page.w.radiusChip) * page.w.pageRound
                        color: choice.modelData.strong ? ColorUtils.applyAlpha(page.w.colWarning, choiceHover.hovered ? 0.4 : 0.25)
                            : ColorUtils.applyAlpha(page.ink, choiceHover.hovered ? 0.16 : 0.08)
                        StyledText {
                            font.family: page.w.pageFamily
                            id: choiceText
                            anchors.centerIn: parent
                            text: choice.modelData.label
                            font.pixelSize: Math.round(page.w.typeMeta * page.k)
                            font.weight: choice.modelData.strong ? Font.DemiBold : Font.Normal
                            color: choice.modelData.strong ? page.w.colWarning : page.ink
                        }
                        HoverHandler { id: choiceHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler {
                            onTapped: {
                                const act = choice.modelData.strong ? warning.accept : warning.cancel
                                if (typeof act === "function") act()
                            }
                        }
                    }
                }
            }
        }
    }

    Flickable {
        id: scroller
        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: list.implicitHeight + Math.round(8 * page.k)
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: list
            width: scroller.width
            spacing: 0

            // ── Model ──
            Section { Layout.topMargin: 0; text: page.w.pageTitleText(Translation.tr("Model")) }
            SettingRow {
                glyph: "deployed_code"
                title: page.w.modelLabel
                line: copilotService.serverOnline ? Translation.tr("Choose the model that answers") : Translation.tr("No model loaded")
                chevron: true
                run: () => page.w.togglePanel("ModelSelector")
            }
            Rule {}
            SettingRow {
                glyph: "dns"
                title: Translation.tr("Backends")
                line: Translation.tr("Active: %1 (%2 configured)")
                    .arg(copilotService.activeBackend ? copilotService.activeBackend.name : Translation.tr("None"))
                    .arg(copilotService.backends.length)
                chevron: true
                run: () => page.w.togglePanel("BackendEditor")
            }
            Rule {}
            SettingRow {
                enabled: copilotService.modelSupportsReasoning
                glyph: "psychology_alt"
                title: Translation.tr("Reasoning")
                line: copilotService.modelSupportsReasoning ? Translation.tr("Instructs model to reason step-by-step before answering")
                    : Translation.tr("Reasoning is not supported by the selected model")
                StyledSwitch {
                    enabled: copilotService.modelSupportsReasoning
                    checked: copilotService.modelSupportsReasoning && copilotService.reasoningActive
                    onToggled: copilotService.reasoningActive = checked
                }
            }
            Rule {}
            SettingRow {
                enabled: copilotService.modelSupportsReasoning && copilotService.reasoningActive
                glyph: "notes"
                title: Translation.tr("Show reasoning text")
                line: Translation.tr("Display the model's thought process above the answer")
                StyledSwitch {
                    checked: copilotService.showReasoningText
                    onToggled: copilotService.showReasoningText = checked
                }
            }

            // ── Appearance ──
            Section { text: page.w.pageTitleText(Translation.tr("Appearance")) }
            SettingRow {
                glyph: "hub"
                title: Translation.tr("Show neural animation")
                line: Translation.tr("Display the live synaptic network canvas during activity")
                StyledSwitch {
                    checked: copilotService.showNeuralViz
                    onToggled: copilotService.showNeuralViz = checked
                }
            }
            Rule {}
            SettingRow {
                glyph: "format_size"
                title: Translation.tr("Text size")
            }
            Segments {
                Layout.fillWidth: true
                Layout.leftMargin: Math.round(36 * page.k)
                Layout.rightMargin: Math.round(6 * page.k)
                Layout.bottomMargin: Math.round(6 * page.k)
                items: [
                    { id: 0.85, label: "85 %" }, { id: 1.0, label: "100 %" },
                    { id: 1.15, label: "115 %" }, { id: 1.25, label: "125 %" }
                ]
                current: Math.round(copilotService.themeFontScale * 100) / 100
                pick: value => copilotService.setThemeFontScale(value)
            }

            // ── Size ──
            Section { text: page.w.pageTitleText(Translation.tr("Size")) }
            SettingRow {
                glyph: "width"
                title: Translation.tr("Width")
                StyledText {
                    font.family: page.w.pageFamily
                    text: Translation.tr("%1 px").arg(page.w.normalWidth)
                    font.pixelSize: Math.round(page.w.typeMeta * page.k)
                    color: page.faint
                }
            }
            SizeSlider { axis: "width" }
            Rule {}
            SettingRow {
                glyph: "height"
                title: Translation.tr("Height")
                StyledText {
                    font.family: page.w.pageFamily
                    text: Translation.tr("%1 px").arg(page.w.normalHeight)
                    font.pixelSize: Math.round(page.w.typeMeta * page.k)
                    color: page.faint
                }
            }
            SizeSlider { axis: "height" }

            // ── Commands ──
            Section { text: page.w.pageTitleText(Translation.tr("Commands")) }
            SettingRow {
                glyph: copilotService.commandMode === "turbo" ? "bolt" : copilotService.commandMode === "full" ? "terminal" : "shield"
                tint: copilotService.commandMode === "turbo" ? page.w.colWarning : page.ink
                title: Translation.tr("Command mode")
                line: copilotService.commandMode === "turbo"
                    ? Translation.tr("In Turbo mode, every command runs at once without confirmation, sudo included (the password is asked in a desktop window). Only commands suggested after a web search are asked first.")
                    : copilotService.commandMode === "full" ? Translation.tr("Full: confirmation required for each command.")
                    : Translation.tr("Restricted: only secure read commands are allowed.")
            }
            Segments {
                Layout.fillWidth: true
                Layout.leftMargin: Math.round(36 * page.k)
                Layout.rightMargin: Math.round(6 * page.k)
                Layout.bottomMargin: Math.round(6 * page.k)
                // Turbo is offered once Full is on: it is a step past Full, never the first one.
                items: {
                    const list = [
                        { id: "restricted", label: Translation.tr("Restricted"), glyph: "shield" },
                        { id: "full", label: Translation.tr("Full"), glyph: "terminal" }
                    ]
                    if (copilotService.commandMode !== "restricted")
                        list.push({ id: "turbo", label: Translation.tr("Turbo"), glyph: "bolt", tint: page.w.colWarning })
                    return list
                }
                current: copilotService.commandMode
                pick: mode => {
                    if (mode === copilotService.commandMode) return
                    page.w.showFullWarning = false
                    page.w.showTurboWarning = false
                    if (mode === "restricted") copilotService.setCommandMode("restricted")
                    else if (mode === "full") {
                        if (copilotService.commandMode === "restricted") page.w.showFullWarning = true
                        else copilotService.setCommandMode("full")
                    } else page.w.showTurboWarning = true
                }
            }
            Warning {
                visible: page.w.showFullWarning
                Layout.bottomMargin: Math.round(6 * page.k)
                title: Translation.tr("Full Mode Activation")
                text: Translation.tr("Full mode allows the AI to propose executing system commands. Every command will always require your prior manual confirmation. Do you want to enable it?")
                cancel: () => page.w.showFullWarning = false
                accept: () => { page.w.showFullWarning = false; copilotService.setCommandMode("full") }
            }
            Warning {
                visible: page.w.showTurboWarning
                Layout.bottomMargin: Math.round(6 * page.k)
                title: Translation.tr("Turbo Mode Activation")
                text: Translation.tr("Warning: In Turbo mode, the agent runs every command at once without asking, including sudo and commands that change or delete files. Only commands suggested after a web search are asked first. Do you really want to enable Turbo mode?")
                cancel: () => page.w.showTurboWarning = false
                accept: () => { page.w.showTurboWarning = false; copilotService.setCommandMode("turbo") }
            }
            Rule {}
            SettingRow {
                glyph: "bolt"
                title: Translation.tr("Quick Prompts")
                line: Translation.tr("%1 prompts available").arg(copilotService.quickPrompts.length)
                chevron: true
                run: () => page.w.togglePanel("QuickPromptEditor")
            }

            // ── Conversation ──
            Section { text: page.w.pageTitleText(Translation.tr("Conversation")) }
            SettingRow {
                enabled: !page.w.conversationEmpty
                glyph: "save"
                title: Translation.tr("Export conversation to Markdown")
                line: copilotService.lastExportPath.length > 0 ? Translation.tr("Last export: %1").arg(page.shortPath(copilotService.lastExportPath)) : ""
                run: () => page.w.exportConversation()
            }
            Rule {}
            SettingRow {
                glyph: "folder_open"
                title: Translation.tr("Export folder")
                line: page.shortPath(page.exportFolder)
                chevron: true
                run: () => exportPicker.open()
            }
            Rule {}
            SettingRow {
                enabled: !page.w.conversationEmpty
                glyph: "delete_sweep"
                tint: page.w.colError
                title: Translation.tr("Clear all context and history")
                run: () => page.w.newConversation()
            }
        }
    }
}
