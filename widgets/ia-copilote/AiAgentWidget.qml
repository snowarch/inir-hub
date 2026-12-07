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

AbstractBackgroundWidget {
    id: root

    CopilotService {
        id: copilotService
        active: root.visible
        exportFolder: String(root._readConfigKey("exportFolder") ?? "")
        notificationsEnabled: root._readConfigKey("notifications") ?? true
    }
    readonly property alias copilotService: copilotService

    Component.onDestruction: {
        copilotService.stopGeneration()
    }

    configEntryName: "custom.ia-copilote"
    property bool showFullWarning: false
    property bool showTurboWarning: false
    defaultConfig: ({
        placementStrategy: "free",
        freeWidth: 440,
        freeHeight: 320,
        widgetScale: 100,
        widgetOpacity: 100,
        colorMode: "auto",
        dim: 0,
        showBackground: true,
        useBlur: false,
        showBorder: true,
        backgroundOpacity: 0.10,
        borderWidth: 1,
        borderOpacity: 0.12,
        cornerRadius: -1,
        x: 60,
        y: 620
    })

    // ── Environment and Available Space Detection (iNiR) ──
    readonly property real screenW: root.desktop?.screen?.width ?? Quickshell.screens[0]?.width ?? 1920
    readonly property real screenH: root.desktop?.screen?.height ?? Quickshell.screens[0]?.height ?? 1080

    readonly property real envZoneBottom: (root.placement && root.placement.zoneBottom > 0)
        ? root.placement.zoneBottom
        : (root.screenH - 48)
    readonly property real envZoneRight: (root.placement && root.placement.zoneRight > 0)
        ? root.placement.zoneRight
        : (root.screenW - 32)

    // Available space from the bottom / right corner of the widget in normal position
    readonly property real spaceBelow: Math.max(0, root.envZoneBottom - (root.y + Math.round(root.normalHeight * root.scaleFactor)))
    readonly property real spaceRight: Math.max(0, root.envZoneRight - (root.x + Math.round(root.normalWidth * root.scaleFactor)))

    // Active state of the settings or sub-editors (Backend, QuickPrompt, Model)
    readonly property bool isSettingsActive: root.showSettings || root.showBackendEditor || root.showQuickPromptEditor || root.showModelSelector

    // ── Full Decoupling of Scale and Pixel Dimensions ──
    // This widget lays out its content with fluid reflow, independent and in pixels (Width x Height).
    // Resizing (drag or settings) must NEVER alter the scaleFactor (no scale increase/decrease).
    readonly property bool freeShape: true
    // The box stays free in every design: a family face (Nihil, iRiS, Prism) is laid out in any width and height, so
    // the edit mode keeps its size grips and the Width and Height rows, which iNiR otherwise holds to S/M/L there.
    readonly property bool freeAllowed: true
    readonly property real _freeFit: 1.0
    readonly property real freeScale: 1.0
    readonly property real scaleFactor: root._baseScale

    // ── Stable Geometry and Dimensions (Anti-Jank / Anti-Slip) ──
    property int _committedWidth: 440
    property int _committedHeight: 320

    // Normal dimensions: STRICTLY locked to _committedWidth / _committedHeight.
    // This guarantees that the iNiR settings sheet (IrisWidgetSheet) and the widget remain
    // 100% STILL (frozen) during any manipulation, eliminating any cursor drift.
    readonly property int normalWidth: root._committedWidth
    readonly property int normalHeight: root._committedHeight

    // Detection of an ongoing resize (either by mouse drag or by the slider in the settings)
    readonly property bool isSizingActive: root._isResizing || root._previewing || _previewSettleTimer.running

    function _syncCommittedSizes(): void {
        let fw = Number(DesktopWidgetLayout.value(root.outputName, root.configEntryName, "freeWidth", 0))
        if (!(fw > 0)) fw = Number(Config.getNestedValue(root._configPath + ".freeWidth", 0))
        if (fw > 0) {
            root._committedWidth = Math.round(fw)
        } else {
            const cw = Number(DesktopWidgetLayout.value(root.outputName, root.configEntryName, "contentWidth", 0))
                || Number(Config.getNestedValue(root._configPath + ".contentWidth", 0)) || 440
            if (cw > 0) root._committedWidth = Math.round(cw)
        }

        let fh = Number(DesktopWidgetLayout.value(root.outputName, root.configEntryName, "freeHeight", 0))
        if (!(fh > 0)) fh = Number(Config.getNestedValue(root._configPath + ".freeHeight", 0))
        if (fh > 0) {
            root._committedHeight = Math.round(fh)
        } else {
            const ch = Number(DesktopWidgetLayout.value(root.outputName, root.configEntryName, "contentHeight", 0))
                || Number(Config.getNestedValue(root._configPath + ".contentHeight", 0)) || 320
            if (ch > 0) root._committedHeight = Math.round(ch)
        }
    }

    // ── Magnetic Snapping (Smart stop against other widgets and edges) ──
    property bool _isSnappedW: false
    property bool _isSnappedH: false

    function _snapSize(rawW: real, rawH: real): var {
        let bestW = rawW
        let bestH = rawH
        const snapDistance = 14
        const gap = (typeof DesktopArrange !== "undefined" && DesktopArrange.gap > 0) ? DesktopArrange.gap : 16
        const room = typeof DesktopArrange !== "undefined" ? DesktopArrange.roomOf(root.outputName) : null
        const others = typeof DesktopArrange !== "undefined" ? DesktopArrange.othersOf(root.outputName, root.editInstanceKey, root._stackId) : []

        // Width snapping (X axis)
        let minDiffW = snapDistance + 1
        const rightTargets = []
        if (room && room.right > 0) {
            rightTargets.push(room.right - root.x)
            rightTargets.push(room.right - gap - root.x)
        }
        for (let i = 0; i < others.length; i++) {
            const o = others[i]
            if (!o || o.w < 2 || o.h < 2) continue
            // 1. Stop just before the neighbor (with gap spacing)
            rightTargets.push(o.x - gap - root.x)
            // 2. Align right edge with the neighbor's right edge
            rightTargets.push(o.x + o.w - root.x)
            // 3. Stop just after the neighbor (with gap spacing)
            rightTargets.push(o.x + o.w + gap - root.x)
        }

        for (let i = 0; i < rightTargets.length; i++) {
            const candidateW = Math.round(rightTargets[i])
            if (candidateW >= root.resizeMinWidth && candidateW <= root.resizeMaxWidth) {
                const diff = Math.abs(rawW - candidateW)
                if (diff <= snapDistance && diff < minDiffW) {
                    minDiffW = diff
                    bestW = candidateW
                }
            }
        }

        // Height snapping (Y axis)
        let minDiffH = snapDistance + 1
        const bottomTargets = []
        if (room && room.bottom > 0) {
            bottomTargets.push(room.bottom - root.y)
            bottomTargets.push(room.bottom - gap - root.y)
        }
        for (let i = 0; i < others.length; i++) {
            const o = others[i]
            if (!o || o.w < 2 || o.h < 2) continue
            // 1. Stop just above the neighbor (with gap spacing)
            bottomTargets.push(o.y - gap - root.y)
            // 2. Align bottom edge with the neighbor's bottom edge
            bottomTargets.push(o.y + o.h - root.y)
            // 3. Stop just below the neighbor (with gap spacing)
            bottomTargets.push(o.y + o.h + gap - root.y)
        }

        for (let i = 0; i < bottomTargets.length; i++) {
            const candidateH = Math.round(bottomTargets[i])
            if (candidateH >= root.resizeMinHeight && candidateH <= root.resizeMaxHeight) {
                const diff = Math.abs(rawH - candidateH)
                if (diff <= snapDistance && diff < minDiffH) {
                    minDiffH = diff
                    bestH = candidateH
                }
            }
        }

        return { w: bestW, h: bestH, snappedW: minDiffW <= snapDistance, snappedH: minDiffH <= snapDistance }
    }

    // Slider handling in the iNiR settings sheet (IrisSheetRows)
    function previewValue(key: string, value: var): void {
        const preview = Object.assign({}, root._resizePreviewValues)
        if (key === "freeWidth") {
            const rawW = Number(value)
            const snapped = (root.dragModifiers & Qt.AltModifier) ? { w: rawW, snappedW: false } : root._snapSize(rawW, root.normalHeight)
            preview.freeWidth = snapped.w
            root._isSnappedW = snapped.snappedW
        } else if (key === "freeHeight") {
            const rawH = Number(value)
            const snapped = (root.dragModifiers & Qt.AltModifier) ? { h: rawH, snappedH: false } : root._snapSize(root.normalWidth, rawH)
            preview.freeHeight = snapped.h
            root._isSnappedH = snapped.snappedH
        } else {
            preview[key] = value
        }
        root._resizePreviewValues = preview
        root._previewing = true
        _previewSettleTimer.stop()
    }

    function settlePreview(): void {
        if (root._resizePreviewValues) {
            let changed = false
            if (root._resizePreviewValues.freeWidth !== undefined) {
                const w = Math.round(Number(root._resizePreviewValues.freeWidth))
                if (w > 0 && w !== root._committedWidth) {
                    root._committedWidth = w
                    changed = true
                }
            }
            if (root._resizePreviewValues.freeHeight !== undefined) {
                const h = Math.round(Number(root._resizePreviewValues.freeHeight))
                if (h > 0 && h !== root._committedHeight) {
                    root._committedHeight = h
                    changed = true
                }
            }
            if (changed) {
                root._showSizeFeedback = true
                sizeFeedbackTimer.restart()
            }
        }
        root._isSnappedW = false
        root._isSnappedH = false
        _previewSettleTimer.restart()
    }

    Timer {
        id: _previewSettleTimer
        interval: 180
        onTriggered: {
            root._resizePreviewValues = ({})
            root._previewing = false
            root._isSnappedW = false
            root._isSnappedH = false
        }
    }

    // Drag handling via the corner handle (IrisSizeGrip):
    // Independent pure-pixel adaptation (Width x Height) with magnetic snapping (stop)
    function beginFreeSize(): void {
        root._isResizing = true
        root._isSnappedW = false
        root._isSnappedH = false
        root._resizePreviewValues = {
            freeWidth: root.normalWidth,
            freeHeight: root.normalHeight
        }
    }

    function previewFreeSize(width: real, height: real): void {
        const rawW = Math.max(root.resizeMinWidth, Math.min(root.resizeMaxWidth, Math.round(width / root.scaleFactor)))
        const rawH = Math.max(root.resizeMinHeight, Math.min(root.resizeMaxHeight, Math.round(height / root.scaleFactor)))
        const snapped = (root.dragModifiers & Qt.AltModifier) ? { w: rawW, h: rawH, snappedW: false, snappedH: false } : root._snapSize(rawW, rawH)
        root._isSnappedW = snapped.snappedW
        root._isSnappedH = snapped.snappedH
        root._resizePreviewValues = { freeWidth: snapped.w, freeHeight: snapped.h }
        root._isResizing = true
    }

    function commitFreeSize(): void {
        const preview = root._resizePreviewValues
        let changed = false
        if (preview && preview.freeWidth !== undefined) {
            const w = Math.round(Number(preview.freeWidth))
            if (w > 0 && w !== root._committedWidth) {
                root._committedWidth = w
                changed = true
            }
        }
        if (preview && preview.freeHeight !== undefined) {
            const h = Math.round(Number(preview.freeHeight))
            if (h > 0 && h !== root._committedHeight) {
                root._committedHeight = h
                changed = true
            }
        }
        if (changed) {
            root._showSizeFeedback = true
            sizeFeedbackTimer.restart()
        }

        root._isResizing = false
        root._resizePreviewValues = ({})
        if (!preview || preview.freeWidth === undefined) return
        const values = { freeWidth: root._committedWidth, freeHeight: root._committedHeight }
        root._setOutputValues(values)
    }

    // The Size rows of the settings page: the box follows the slider while it moves (snapped against the neighbours, as
    // the grips are), and is stored on release where the grips store it. iNiR's own sheet applies only on release.
    function beginLiveSize(): void {
        root._isResizing = true
    }
    function liveSize(width: real, height: real): void {
        const snapped = (root.dragModifiers & Qt.AltModifier) ? { w: width, h: height } : root._snapSize(Math.round(width), Math.round(height))
        root._committedWidth = Math.max(root.resizeMinWidth, Math.min(root.resizeMaxWidth, Math.round(snapped.w)))
        root._committedHeight = Math.max(root.resizeMinHeight, Math.min(root.resizeMaxHeight, Math.round(snapped.h)))
    }
    function commitLiveSize(): void {
        root._isResizing = false
        root._setOutputValues({ freeWidth: root._committedWidth, freeHeight: root._committedHeight })
        root._showSizeFeedback = true
        sizeFeedbackTimer.restart()
    }

    function cancelFreeSize(): void {
        root._isResizing = false
        root._resizePreviewValues = ({})
        root._showSizeFeedback = false
        sizeFeedbackTimer.stop()
    }

    // Real-time previewed dimensions (during the drag OR the settings slider)
    readonly property int previewTargetWidth: {
        if (root._resizePreviewValues && root._resizePreviewValues.freeWidth !== undefined) {
            return Math.max(root.resizeMinWidth, Math.min(root.resizeMaxWidth, Math.round(Number(root._resizePreviewValues.freeWidth))))
        }
        return root.normalWidth
    }
    readonly property int previewTargetHeight: {
        if (root._resizePreviewValues && root._resizePreviewValues.freeHeight !== undefined) {
            return Math.max(root.resizeMinHeight, Math.min(root.resizeMaxHeight, Math.round(Number(root._resizePreviewValues.freeHeight))))
        }
        return root.normalHeight
    }

    // Comfortable expansion targets for the settings
    readonly property int targetExpandedHeight: Math.min(540, Math.max(440, Math.round(root.normalHeight + Math.min(root.spaceBelow, 200))))
    readonly property int targetExpandedWidth: Math.min(740, Math.max(580, Math.round(root.normalWidth + Math.min(root.spaceRight, 260))))

    // Adaptive strategy depending on the environment:
    // 1. If >= 140px free below -> Enlarge the widget in HEIGHT
    // 2. Else if >= 160px free on the right -> Enlarge the widget in WIDTH
    // 3. Else -> Replace the view in place without overflowing the screen
    readonly property string expansionStrategy: "normal"

    readonly property int currentContentWidth: root.normalWidth
    readonly property int currentContentHeight: root.normalHeight

    implicitWidth: Math.round(root.currentContentWidth * scaleFactor)
    implicitHeight: Math.round(root.currentContentHeight * scaleFactor)

    Behavior on implicitWidth {
        enabled: root._geometryReady && !root.isSizingActive && Appearance.animationsEnabled
        NumberAnimation { duration: root.motionReveal; easing.type: Easing.OutCubic }
    }
    Behavior on implicitHeight {
        enabled: root._geometryReady && !root.isSizingActive && Appearance.animationsEnabled
        NumberAnimation { duration: root.motionReveal; easing.type: Easing.OutCubic }
    }

    resizableAxes: ({ width: "freeWidth", height: "freeHeight" })
    resizeMinWidth: 340
    resizeMinHeight: 240
    resizeMaxWidth: Math.max(1200, Math.round(root.scaledScreenWidth || Screen.width || 1920))
    resizeMaxHeight: Math.max(800, Math.round(root.scaledScreenHeight || Screen.height || 1080))

    // ── Visual Feedback Handling (Brief Preview / Ghost Preview) ──
    property bool _showSizeFeedback: false
    Timer {
        id: sizeFeedbackTimer
        interval: 1200
        repeat: false
        onTriggered: root._showSizeFeedback = false
    }

    onOutputNameChanged: root._syncCommittedSizes()

    onQuickControlsOpenChanged: {
        if (!root.quickControlsOpen) {
            root._syncCommittedSizes()
        }
    }

    // A size written by the edit sheet's Width and Height rows shows at once, sheet open: only a resize in progress
    // (grips, the settings page's sliders) keeps its own live size until it commits.
    Connections {
        target: Config
        function onRevisionChanged(): void {
            if (!root.isSizingActive) {
                root._syncCommittedSizes()
            }
        }
    }

    // ── Game Mode and Power Saver Detection ──
    readonly property bool gameModeActive: (typeof GameMode !== "undefined" && GameMode.active) || Appearance.gameModeMinimal
    readonly property bool saverActive: !root.powerActive
        || (typeof GlobalStates !== "undefined" && GlobalStates.screenLocked)
        || (typeof PowerProfiles !== "undefined" && PowerProfiles.profile === PowerProfile.PowerSaver)
    readonly property bool animationDisabled: root.gameModeActive || root.saverActive || !root.powerActive || !root.motionActive

    needsColText: true
    readonly property real fontScale: copilotService.themeFontScale
    readonly property string effectiveFontFamily: copilotService.resolvedThemeFontFamily.length > 0
        ? copilotService.resolvedThemeFontFamily
        : root.designed && root.faceFont.length > 0 ? root.faceFont
        : (root.widgetBodyFamily || Qt.application.font.family)
    // Type, shape and motion follow the active family; the text size setting scales the type.
    readonly property int typeFootnote: Math.max(9, Math.round(FamilyStyle.typeFootnote * root.fontScale))
    readonly property int typeMeta: Math.max(10, Math.round(FamilyStyle.typeMeta * root.fontScale))
    readonly property int typeLabel: Math.max(11, Math.round(FamilyStyle.typeLabel * root.fontScale))
    readonly property int typeTitle: Math.max(13, Math.round(FamilyStyle.typeTitle * root.fontScale))
    readonly property int fontSmallerPx: root.typeMeta
    readonly property int fontNormalPx: root.typeLabel
    readonly property real radiusChip: FamilyStyle.radiusChip
    readonly property real radiusControl: root.widgetControlRadius
    readonly property real radiusCard: root.widgetCardRadius
    readonly property int motionFast: FamilyStyle.motionEnabled ? FamilyStyle.feedbackDuration : 0
    readonly property int motionReveal: FamilyStyle.motionEnabled ? FamilyStyle.revealDuration : 0
    readonly property int motionMove: FamilyStyle.motionEnabled ? FamilyStyle.moveDuration : 0

    // ── Style: how the conversation and the prompt are drawn (the "style" row of the edit sheet) ──
    readonly property var styleFiles: ({
        bubbles: "BubblesStyle", console: "ConsoleStyle", orb: "OrbStyle",
        spotlight: "SpotlightStyle", journal: "JournalStyle", instrument: "InstrumentStyle"
    })
    readonly property string styleKey: {
        const key = String(root._readConfigKey("style") ?? "bubbles")
        return root.styleFiles[key] !== undefined && root.styleReady.includes(key) ? key : "bubbles"
    }
    // Styles built so far; the others fall back to Bulles until they exist.
    readonly property var styleReady: ["bubbles", "console", "orb", "spotlight", "journal", "instrument"]
    readonly property string styleFile: root.styleFiles[root.styleKey]

    // The conversation for the styles: the finished turns (they change only when a turn is saved) and the turn
    // under way (it changes with every token), kept apart so a long history is not rebuilt for each token.
    readonly property var pastTurns: {
        const h = copilotService.conversationHistory ?? []
        const out = []
        for (let i = 0; i < h.length; i++) {
            if (h[i]?.role !== "user") continue
            const next = h[i + 1]
            out.push({ q: String(h[i].content ?? ""), a: next?.role === "assistant" ? String(next.content ?? "") : "" })
        }
        const last = out[out.length - 1]
        if (last && last.q === copilotService.lastQuestion && last.a === copilotService.lastAnswer) out.pop()
        return out
    }
    readonly property bool hasLiveTurn: copilotService.lastQuestion.length > 0 || copilotService.isGenerating
    readonly property bool conversationEmpty: root.pastTurns.length === 0 && !root.hasLiveTurn

    // What the style wants from the host: the network over the whole area (or its own orb), and the plate.
    readonly property string neuralShape: root.styleKey === "orb" ? "none" : "field"
    // Spotlight floats its own bars on the wallpaper: settings and models still get the plate.
    readonly property bool stylePlated: root.styleKey !== "spotlight" || root.isSettingsActive

    // Figures for the styles that show them (Console, Instrument).
    readonly property string commandModeLabel: copilotService.commandMode === "turbo" ? Translation.tr("Turbo")
        : copilotService.commandMode === "full" ? Translation.tr("Full") : Translation.tr("Restricted")
    readonly property string modelLabel: copilotService.currentModel ? copilotService.formatModelName(copilotService.currentModel)
        : (copilotService.activeBackend ? copilotService.activeBackend.name : Translation.tr("No backend"))
    // Tokens in the conversation, estimated at four characters each: the servers do not report it.
    readonly property int contextUsed: {
        let chars = copilotService.lastQuestion.length + copilotService.lastAnswer.length
        for (const m of copilotService.conversationHistory ?? []) chars += String(m?.content ?? "").length
        return Math.round(chars / 4)
    }
    // Seconds from sending to the first token of the turn under way (or of the last one).
    property double _sentAt: 0
    property real firstTokenSeconds: -1
    Connections {
        target: copilotService
        function onLastAnswerChanged(): void { root._markFirstToken() }
        function onReasoningTextChanged(): void { root._markFirstToken() }
    }
    function _markFirstToken(): void {
        if (root._sentAt > 0 && (copilotService.lastAnswer.length > 0 || copilotService.reasoningText.length > 0)) {
            root.firstTokenSeconds = (Date.now() - root._sentAt) / 1000
            root._sentAt = 0
        }
    }

    // Sends a question from any style: the network wakes up and fires from its centre.
    // Slash commands, typed in the prompt field: handled here, never sent to the model. Anything else starting with
    // "/" (a path, say) goes to the model as usual.
    function runSlashCommand(q: string): bool {
        const name = q.split(/\s+/)[0].toLowerCase()
        if (name === "/clear" || name === "/new" || name === "/reset") {
            root.newConversation()
            return true
        }
        if (name === "/stop") {
            copilotService.stopGeneration()
            return true
        }
        if (name === "/export") {
            root.exportConversation()
            return true
        }
        if (name === "/help") {
            copilotService.lastQuestion = "/help"
            copilotService.lastAnswer = Translation.tr("**Commands**\n\n- `/clear` (or `/new`): start a new conversation, from zero\n- `/stop`: stop the answer being written\n- `/export`: export the conversation to Markdown\n- `/help`: this list")
            return true
        }
        return false
    }
    // A new conversation: the old one lifts away, the network is born again, the empty page comes up from below.
    // Without motion (game mode, saver, reduced motion) it is cleared at once.
    function newConversation(): void {
        if (root.animationDisabled || root.motionMove === 0) {
            copilotService.clearConversation()
            return
        }
        exportAnimation.stop()
        newConversationAnimation.restart()
    }
    // An export: the conversation leaves to the side, as if sent, and comes back; the file is written meanwhile.
    function exportConversation(): void {
        copilotService.exportConversation()
        if (root.animationDisabled || root.motionMove === 0 || newConversationAnimation.running) return
        exportAnimation.restart()
    }
    function sendPrompt(text: string): void {
        const q = String(text ?? "").trim()
        if (q.startsWith("/") && root.runSlashCommand(q)) return
        if (q.length === 0 || copilotService.isGenerating) return
        root._sentAt = Date.now()
        root.firstTokenSeconds = -1
        neuralCanvas.triggerBurst()
        if (typeof styleLoader.item?.burst === "function") styleLoader.item.burst()
        if (!birthAnimation.running) birthAnimation.restart()
        copilotService.sendUserMessage(q)
    }
    function closePanels(): void {
        root.showSettings = false
        root.showBackendEditor = false
        root.showQuickPromptEditor = false
        root.showModelSelector = false
    }
    // The agent is asked and has not written yet: the styles show WaitingLabel.
    readonly property bool awaitingAnswer: copilotService.isGenerating && copilotService.lastAnswer.length === 0
    // The look of the shared pages, given by the style: its family, how round its corners are, and how it titles.
    readonly property var _skin: styleLoader.item?.skin ?? null
    readonly property string pageFamily: root._skin?.family ?? root.effectiveFontFamily
    readonly property real pageRound: root._skin?.round ?? 1
    function pageTitleText(text: string): string {
        const t = (root._skin?.prefix ?? "") + text
        return root._skin?.caps ? t.toUpperCase() : (root._skin?.prefix ? t.toLowerCase() : t)
    }
    function togglePanel(name: string): void {
        const open = !root["show" + name]
        root.closePanels()
        root["show" + name] = open
    }
    readonly property string panelTitle: root.showModelSelector ? Translation.tr("Models")
        : root.showBackendEditor ? Translation.tr("Backends")
        : root.showQuickPromptEditor ? Translation.tr("Quick prompts")
        : Translation.tr("Settings")
    readonly property string panelGlyph: root.showModelSelector ? "deployed_code"
        : root.showBackendEditor ? "dns"
        : root.showQuickPromptEditor ? "bolt"
        : "settings"

    // What a family face (faces/) shows in its head, and where it leaves room for the conversation and the prompt.
    readonly property string widgetTitle: Translation.tr("AI Copilot")
    readonly property bool widgetBusy: root.aiState === "thinking" || root.aiState === "generating"
    readonly property string widgetStatusText: {
        if (!copilotService.serverOnline) return Translation.tr("Offline")
        if (root.aiState === "thinking") return Translation.tr("Thinking")
        if (root.aiState === "generating") return Translation.tr("Writing")
        return Translation.tr("Ready")
    }
    property real faceBodyTop: -1
    property real faceBodyLeft: -1
    property real faceBodyRight: -1
    function placeFaceBody(top: real, left: real, right: real): void {
        root.faceBodyTop = top
        root.faceBodyLeft = left
        root.faceBodyRight = right
    }
    readonly property bool faceHolds: root.familyFaced && root.faceBodyTop >= 0
    // The design the face wears ("iris", "prism"; empty for Nihil's own face and without a face), and its type: the
    // styles take the design's grammar inside too (iRiS: the accent leads, round badges, soft tonal fills; Prism: no
    // bubbles or cards on the smoked slab, bold headings on the left, one live mark in the accent).
    property string faceDesign: ""
    property string faceFont: ""
    property var _faceOwner: null
    function wearFace(face: var, design: string, font: string): void {
        root._faceOwner = face
        root.faceDesign = design
        root.faceFont = font
    }
    // Only the face that wears it takes it off: a new face may already be in place when the old one goes.
    function leaveFace(face: var): void {
        if (root._faceOwner !== face) return
        root._faceOwner = null
        root.faceDesign = ""
        root.faceFont = ""
    }
    readonly property string design: root.faceHolds ? root.faceDesign : ""
    readonly property bool designIris: root.design === "iris"
    readonly property bool designPrism: root.design === "prism"
    readonly property bool designed: root.designIris || root.designPrism
    // Prism's keys: round, a quiet step above the slab, in the ink.
    readonly property color prismKey: ColorUtils.applyAlpha(root.surfaceInk, 0.13)

    // Colours come from the active family's widget look (AbstractBackgroundWidget), which already picks them
    // readable on the plate the person chose; the widget's palette roles are set in iNiR's edit sheet.
    readonly property color surfaceInk: root.widgetInk
    readonly property color inkMuted: root.widgetInkMuted
    readonly property color inkSubtle: root.widgetInkSubtle
    readonly property color colAccent: root.widgetAccentVisible
    readonly property color colEdge: root.widgetAccent2Visible
    readonly property color colThinking: root.widgetAccent3Visible
    readonly property color colWarning: root.widgetSemanticForeground("warning")
    readonly property color colError: root.widgetSemanticForeground("signal")
    readonly property color colSuccess: ColorUtils.ensureReadable(FamilyStyle.success, root.widgetPlateColor, 4.5)
    readonly property color colBadgeBg: FamilyStyle.raised
    // The pages (settings, models, backends, quick prompts) sit on the widget's own plate: no card of their own.
    readonly property color overlayBackground: "transparent"

    // ── Internal reasoning display control (bound directly to copilotService.showReasoningText) ──
    readonly property bool thinkingShown: copilotService.showReasoningText

    readonly property bool rawAlive: copilotService.serverOnline && (copilotService.loadedModelsCount > 0 || copilotService.availableModels.length > 0)
    property bool alive: rawAlive

    // Interactive overlays
    property bool showModelSelector: false
    property bool showSettings: false
    property bool showBackendEditor: false
    property bool showQuickPromptEditor: false

    Timer {
        id: deathDebounceTimer
        interval: 2000
        repeat: false
        onTriggered: {
            if (!root.rawAlive && !copilotService.isGenerating && !copilotService.isExternalGenerating) {
                root.alive = false
            }
        }
    }

    onRawAliveChanged: {
        if (rawAlive) {
            deathDebounceTimer.stop()
            root.alive = true
        } else {
            if (!copilotService.isGenerating && !copilotService.isExternalGenerating) {
                deathDebounceTimer.restart()
            }
        }
    }

    Connections {
        target: copilotService
        function onIsGeneratingChanged() {
            if (!copilotService.isGenerating && !copilotService.isExternalGenerating && !root.rawAlive) {
                deathDebounceTimer.restart()
            }
        }
        function onIsExternalGeneratingChanged() {
            if (!copilotService.isGenerating && !copilotService.isExternalGenerating && !root.rawAlive) {
                deathDebounceTimer.restart()
            }
        }
    }

    // ── AI activity detection (Animation strictly OFF when the AI is idle) ──
    readonly property bool isAiActing: copilotService.isGenerating
        || copilotService.isExternalGenerating
        || copilotService.isReasoning
        || copilotService.isExternalReasoning

    // Temporary preview while adjusting the points in the settings
    property bool isPreviewing: previewAnimTimer.running
    Timer {
        id: previewAnimTimer
        interval: 1800
        repeat: false
    }
    function triggerPreview(): void {
        previewAnimTimer.restart()
    }

    readonly property bool shouldAnimate: (root.isAiActing || root.isPreviewing || root.birthAnimActive || root.deathAnimActive)
        && !root.animationDisabled

    // [C1] State machine: "collapsed" (no model), "frozen" (model loaded, AI idle), "thinking" (reasoning), "generating" (synthesis)
    readonly property string aiState: {
        if (!root.alive) return "collapsed"
        if (copilotService.isReasoning || copilotService.isExternalReasoning) return "thinking"
        if (copilotService.isGenerating || copilotService.isExternalGenerating) return "generating"
        return "frozen"
    }

    // Activity factor with smooth transition (1s to frozen, 0.6s on wake-up)
    property real activityFactor: (root.aiState === "thinking" || root.aiState === "generating") ? 1.0 : 0.0
    Behavior on activityFactor {
        id: activityBehavior
        NumberAnimation {
            duration: (root.aiState === "thinking" || root.aiState === "generating") ? 600 : 1000
            easing.type: Easing.InOutQuad
        }
    }

    // Assembly parameter (0.0 = collapsed central point, 1.0 = full network)
    property real assemble: root.alive ? 1.0 : 0.0
    property real birthPulse: 0.0
    property real birthRings: 0.0
    property bool birthAnimActive: false
    property bool deathAnimActive: false

    ParallelAnimation {
        id: birthAnimation
        running: false
        onStarted: {
            root.birthAnimActive = true
            neuralCanvas.resetClock()
        }
        onFinished: {
            root.birthAnimActive = false
            root.birthRings = 0.0
            root.birthPulse = 0.0
            root.assemble = 1.0
            neuralCanvas.repaint()
        }

        SequentialAnimation {
            NumberAnimation { target: root; property: "birthPulse"; from: 0.0; to: 1.0; duration: root.motionFast; easing.type: Easing.OutQuad }
            NumberAnimation { target: root; property: "birthPulse"; from: 1.0; to: 0.0; duration: root.motionFast; easing.type: Easing.InQuad }
        }
        SequentialAnimation {
            NumberAnimation { target: root; property: "birthRings"; from: 0.0; to: 1.0; duration: 1200; easing.type: Easing.OutQuad }
            PropertyAction { target: root; property: "birthRings"; value: 0.0 }
        }
        SequentialAnimation {
            PauseAnimation { duration: root.motionMove }
            NumberAnimation { target: root; property: "assemble"; from: 0.0; to: 1.0; duration: 1450; easing.type: Easing.OutCubic }
        }
    }

    // Moves the conversation (the style), for a new conversation and for an export.
    property real pageShiftX: 0
    property real pageShiftY: 0
    property real pageOpacity: 1

    SequentialAnimation {
        id: newConversationAnimation
        onStopped: { root.pageShiftX = 0; root.pageShiftY = 0; root.pageOpacity = 1 }
        ParallelAnimation {
            NumberAnimation { target: root; property: "pageOpacity"; to: 0; duration: 200; easing.type: Easing.InCubic }
            NumberAnimation { target: root; property: "pageShiftY"; to: -Math.round(28 * root.scaleFactor); duration: 200; easing.type: Easing.InCubic }
        }
        ScriptAction {
            script: {
                copilotService.clearConversation()
                root.pageShiftY = Math.round(18 * root.scaleFactor)
                neuralCanvas.triggerBurst()
                if (typeof styleLoader.item?.burst === "function") styleLoader.item.burst()
                birthAnimation.restart()
            }
        }
        PauseAnimation { duration: 60 }
        ParallelAnimation {
            NumberAnimation { target: root; property: "pageOpacity"; to: 1; duration: 320; easing.type: Easing.OutCubic }
            NumberAnimation { target: root; property: "pageShiftY"; to: 0; duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
        }
    }

    SequentialAnimation {
        id: exportAnimation
        onStopped: { root.pageShiftX = 0; root.pageOpacity = 1 }
        ParallelAnimation {
            NumberAnimation { target: root; property: "pageShiftX"; to: Math.round(36 * root.scaleFactor); duration: 180; easing.type: Easing.InCubic }
            NumberAnimation { target: root; property: "pageOpacity"; to: 0; duration: 180; easing.type: Easing.InCubic }
        }
        ScriptAction { script: { root.pageShiftX = -Math.round(20 * root.scaleFactor); neuralCanvas.triggerBurst() } }
        ParallelAnimation {
            NumberAnimation { target: root; property: "pageShiftX"; to: 0; duration: 320; easing.type: Easing.OutCubic }
            NumberAnimation { target: root; property: "pageOpacity"; to: 1; duration: 280; easing.type: Easing.OutCubic }
        }
    }

    ParallelAnimation {
        id: deathAnimation
        running: false
        onStarted: {
            root.deathAnimActive = true
            neuralCanvas.resetClock()
        }
        onFinished: {
            root.deathAnimActive = false
            root.birthRings = 0.0
            root.birthPulse = 0.0
            root.assemble = 0.0
            neuralCanvas.repaint()
        }

        NumberAnimation { target: root; property: "assemble"; from: 1.0; to: 0.0; duration: 1300; easing.type: Easing.InOutCubic }
        SequentialAnimation {
            NumberAnimation { target: root; property: "birthRings"; from: 1.0; to: 0.0; duration: 1100; easing.type: Easing.InQuad }
            PropertyAction { target: root; property: "birthRings"; value: 0.0 }
        }
    }

    onAliveChanged: {
        if (alive) {
            deathAnimation.stop()
            root.deathAnimActive = false
            if (root.aiState === "thinking" || root.aiState === "generating") {
                birthAnimation.restart()
            } else {
                root.assemble = 1.0
                neuralCanvas.initNetwork()
            }
        } else {
            birthAnimation.stop()
            root.birthAnimActive = false
            deathAnimation.restart()
        }
    }

    // Wake-up animations (model loading) and end-of-generation animations
    Connections {
        target: copilotService
        function onIsLoadingModelChanged() {
            if (!copilotService.isLoadingModel && copilotService.loadedModelsCount > 0) {
                if (deathAnimation.running) {
                    deathAnimation.stop()
                    root.deathAnimActive = false
                }
                if (!birthAnimation.running) birthAnimation.restart()
            }
        }
        function onIsGeneratingChanged() {
            if (!copilotService.isGenerating && copilotService.lastAnswer.length > 0) {
                neuralCanvas.triggerBurst()
            }
        }
    }

    readonly property real effectiveCornerRadius: root.cornerRadiusOverride >= 0 ? root.cornerRadiusOverride : root.widgetCardRadius

    // iNiR MATERIAL SURFACE (Island Plate / Glass / Acrylic / Solid & Wallpaper)
    WidgetSurface {
        id: desktopWidgetSurface
        widget: root
        anchors.fill: parent
        z: -2
        surfaceRadius: root.effectiveCornerRadius
        shown: !root.familyFaced && root.stylePlated && root.showBackground && (root.backgroundOpacity > 0 || root.borderWidth > 0 || root.effectiveBlur)
    }





    // The synaptic network, shown only while the model works (and while it wakes up or falls asleep).
    readonly property bool neuralActive: root.aiState === "thinking" || root.aiState === "generating" || activityBehavior.running
        || root.isPreviewing || root.birthAnimActive || root.deathAnimActive
    NeuralField {
        id: neuralCanvas
        anchors.fill: parent
        z: 0
        opacity: root.neuralActive ? 1.0 : 0.0
        visible: root.neuralShape === "field" && copilotService.showNeuralViz && !root.isSettingsActive && opacity > 0.001
        Behavior on opacity { NumberAnimation { duration: 450; easing.type: Easing.InOutQuad } }

        mode: "field"
        aiState: root.aiState
        activity: root.activityFactor
        assemble: root.assemble
        birthRings: root.birthRings
        birthPulse: root.birthPulse
        birthActive: root.birthAnimActive
        deathActive: root.deathAnimActive
        connecting: copilotService.isGenerating && copilotService.lastAnswer.length === 0 && copilotService.reasoningText.length === 0
        // The LM Studio window's own generations give no rate: a steady middle pace.
        streaming: (root.aiState === "thinking" || root.aiState === "generating") && !connecting
        tokensPerSecond: copilotService.isExternalGenerating && !copilotService.isGenerating ? 22 : copilotService.tokensPerSecond
        running: root.neuralShape === "field" && !root.animationDisabled && copilotService.showNeuralViz && root.neuralActive
        nodeCount: Math.max(12, Math.min(256, Math.round(Number(root._readConfigKey("nodeCount") ?? 36))))
        scaleFactor: root.scaleFactor
        cornerRadius: root.effectiveCornerRadius
        nodeColor: root.colAccent
        edgeColor: root.colEdge
        thinkColor: root.colThinking
        sparkColor: root.surfaceInk
    }


    // ── Content area: inside the plate, or where a family face leaves room ──
    Item {
        id: contentArea
        anchors.fill: parent
        anchors.topMargin: root.faceHolds ? Math.round(root.faceBodyTop) : Math.round(12 * root.scaleFactor)
        anchors.leftMargin: root.faceHolds ? Math.round(root.faceBodyLeft) : Math.round(12 * root.scaleFactor)
        anchors.rightMargin: root.faceHolds ? Math.round(root.faceBodyRight) : Math.round(12 * root.scaleFactor)
        anchors.bottomMargin: root.faceHolds ? Math.round(root.faceBodyLeft) : Math.round(12 * root.scaleFactor)

        // The chosen style draws the conversation and the prompt (styles/).
        Loader {
            id: styleLoader
            anchors.fill: parent
            visible: !root.isSettingsActive
            opacity: root.pageOpacity
            transform: Translate { x: root.pageShiftX; y: root.pageShiftY }
            function load(): void { styleLoader.setSource(Qt.resolvedUrl("styles/" + root.styleFile + ".qml"), { w: root }) }
            // A style that fails to load leaves the widget usable: Bulles takes its place.
            onStatusChanged: if (status === Loader.Error && root.styleFile !== "BubblesStyle") {
                console.warn("[ia-copilote] style failed to load, falling back to Bubbles:", root.styleFile)
                styleLoader.setSource(Qt.resolvedUrl("styles/BubblesStyle.qml"), { w: root })
            }
            Component.onCompleted: load()
            Connections {
                target: root
                function onStyleFileChanged(): void { styleLoader.load() }
            }
        }

        // Settings, backends, quick prompts and models: the same pages in every style, over the whole area.
        Item {
            id: panelLayer
            anchors.fill: parent
            visible: root.isSettingsActive

            RowLayout {
                id: panelHead
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: Math.round(28 * root.scaleFactor)
                spacing: Math.round(6 * root.scaleFactor)
                MaterialSymbol {
                    text: root.panelGlyph
                    iconSize: Math.round(16 * root.scaleFactor)
                    color: root.colAccent
                }
                StyledText {
                    Layout.fillWidth: true
                    text: root.pageTitleText(root.panelTitle)
                    font.pixelSize: Math.round(root.typeLabel * root.scaleFactor)
                    font.weight: root.widgetLabelWeight
                    font.family: root._skin ? root.pageFamily : root.widgetTitleFamily
                    font.letterSpacing: root._skin?.caps ? Math.round(1.2 * root.scaleFactor) : 0
                    color: root.surfaceInk
                    elide: Text.ElideRight
                }
                RippleButton {
                    implicitWidth: Math.round(26 * root.scaleFactor)
                    implicitHeight: implicitWidth
                    buttonRadius: root.radiusControl * root.pageRound
                    colBackground: "transparent"
                    colBackgroundHover: ColorUtils.applyAlpha(root.surfaceInk, 0.1)
                    colRipple: ColorUtils.applyAlpha(root.surfaceInk, 0.16)
                    downAction: root.closePanels
                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        text: "close"
                        iconSize: Math.round(16 * root.scaleFactor)
                        color: root.surfaceInk
                    }
                    StyledToolTip { text: Translation.tr("Close") }
                }
            }

            Item {
                anchors.fill: parent
                anchors.topMargin: panelHead.height + Math.round(6 * root.scaleFactor)

            // BACKEND MANAGEMENT OVERLAY
            BackendEditor {
                id: backendEditorView
                copilotService: root.copilotService
                anchors.fill: parent
                visible: root.showBackendEditor
                scaleFactor: root.scaleFactor
                surfaceInk: root.surfaceInk
                colAccent: root.colAccent
                colError: root.colError
                colSuccess: root.colSuccess
                fontSmallerPx: root.fontSmallerPx
                pageFamily: root.pageFamily
                pageRound: root.pageRound
                overlayBackground: "transparent"
                z: 70
                onClosed: root.showBackendEditor = false
            }

            // QUICK PROMPT MANAGEMENT OVERLAY
            QuickPromptEditor {
                id: quickPromptEditorView
                copilotService: root.copilotService
                anchors.fill: parent
                visible: root.showQuickPromptEditor
                scaleFactor: root.scaleFactor
                surfaceInk: root.surfaceInk
                colAccent: root.colAccent
                colError: root.colError
                fontSmallerPx: root.fontSmallerPx
                pageFamily: root.pageFamily
                pageRound: root.pageRound
                overlayBackground: "transparent"
                z: 70
                onClosed: root.showQuickPromptEditor = false
            }

            // GLOBAL SETTINGS OVERLAY
            SettingsPanel {
                id: settingsOverlay
                w: root
                anchors.fill: parent
            }

            // LM STUDIO-STYLE MODEL SELECTOR OVERLAY
            ModelSelector {
                id: modelSelectorOverlay
                w: root
                anchors.fill: parent
            }

            }
        }
    }

    // ── Stop Lines & Preview Frame (Widget stop lines & Ghost Preview) ──
    Item {
        id: resizePreviewContainer
        z: 99999
        x: 0
        y: 0
        width: Math.round((root.isSizingActive ? root.previewTargetWidth : root.normalWidth) * root.scaleFactor)
        height: Math.round((root.isSizingActive ? root.previewTargetHeight : root.normalHeight) * root.scaleFactor)

        opacity: (root.isSizingActive || root._showSizeFeedback) ? 1.0 : 0.0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation { duration: root.motionFast; easing.type: Easing.OutCubic }
        }

        // Projection ghost frame
        Rectangle {
            anchors.fill: parent
            radius: root.effectiveCornerRadius
            color: ColorUtils.applyAlpha(root.colAccent, root.isSizingActive ? 0.07 : 0.03)
            border.width: root.isSizingActive ? 1.5 : 1.0
            border.color: ColorUtils.applyAlpha(root.colAccent, root.isSizingActive ? 0.60 : 0.35)
        }

        // ── Right vertical stop line (Where the widget width will stop) ──
        Item {
            id: widthStopLine
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            anchors.topMargin: -12
            anchors.bottomMargin: -12
            width: 14
            x: parent.width - 7
            visible: root.isSizingActive && ((root._resizePreviewValues && root._resizePreviewValues.freeWidth !== undefined) || root._isResizing)

            // Accent glow
            Rectangle {
                anchors.centerIn: parent
                width: 8
                height: parent.height
                radius: root.radiusChip
                color: ColorUtils.applyAlpha(root.colAccent, 0.25)
            }
            // Sharp stop line
            Rectangle {
                anchors.centerIn: parent
                width: 3
                height: parent.height
                radius: 1.5
                color: root.colAccent
            }
            // Indicator dot at the top of the stop line
            Rectangle {
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                width: widthPillRow.implicitWidth + 14
                height: 20
                radius: root.radiusCard
                color: ColorUtils.applyAlpha(root.colBadgeBg, 0.94)
                border.width: 1.5
                border.color: root._isSnappedW ? root.colEdge : root.colAccent
                RowLayout {
                    id: widthPillRow
                    anchors.centerIn: parent
                    spacing: 4
                    MaterialSymbol {
                        text: root._isSnappedW ? "magnet" : "straighten"
                        iconSize: 11
                        color: root._isSnappedW ? root.colEdge : root.colAccent
                    }
                    StyledText {
                        text: Math.round(root.previewTargetWidth) + " px"
                        font.pixelSize: root.typeFootnote
                        font.weight: Font.Bold
                        color: root._isSnappedW ? root.colEdge : root.surfaceInk
                    }
                }
            }
        }

        // ── Bottom horizontal stop line (Where the widget height will stop) ──
        Item {
            id: heightStopLine
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: -12
            anchors.rightMargin: -12
            height: 14
            y: parent.height - 7
            visible: root.isSizingActive && ((root._resizePreviewValues && root._resizePreviewValues.freeHeight !== undefined) || root._isResizing)

            // Accent glow
            Rectangle {
                anchors.centerIn: parent
                width: parent.width
                height: 8
                radius: root.radiusChip
                color: ColorUtils.applyAlpha(root._isSnappedH ? root.colEdge : root.colAccent, 0.25)
            }
            // Sharp stop line
            Rectangle {
                anchors.centerIn: parent
                width: parent.width
                height: 3
                radius: 1.5
                color: root._isSnappedH ? root.colEdge : root.colAccent
            }
            // Indicator dot to the left of the stop line
            Rectangle {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.leftMargin: 12
                width: heightPillRow.implicitWidth + 14
                height: 20
                radius: root.radiusCard
                color: ColorUtils.applyAlpha(root.colBadgeBg, 0.94)
                border.width: 1.5
                border.color: root._isSnappedH ? root.colEdge : root.colAccent
                RowLayout {
                    id: heightPillRow
                    anchors.centerIn: parent
                    spacing: 4
                    MaterialSymbol {
                        text: root._isSnappedH ? "magnet" : "straighten"
                        iconSize: 11
                        color: root._isSnappedH ? root.colEdge : root.colAccent
                    }
                    StyledText {
                        text: Math.round(root.previewTargetHeight) + " px"
                        font.pixelSize: root.typeFootnote
                        font.weight: Font.Bold
                        color: root._isSnappedH ? root.colEdge : root.surfaceInk
                    }
                }
            }
        }

        // Central dimensions indicator badge
        Rectangle {
            anchors.centerIn: parent
            width: previewBadgeRow.implicitWidth + 24
            height: Math.round(28 * root.scaleFactor)
            radius: height / 2
            color: ColorUtils.applyAlpha(root.colBadgeBg, 0.92)
            border.width: 1
            border.color: ColorUtils.applyAlpha(root.colAccent, 0.6)

            RowLayout {
                id: previewBadgeRow
                anchors.centerIn: parent
                spacing: 6
                MaterialSymbol {
                    text: root.isSizingActive ? "aspect_ratio" : "check"
                    iconSize: 14
                    color: root.colAccent
                }
                StyledText {
                    text: Math.round(root.isSizingActive ? root.previewTargetWidth : root.normalWidth) + " × " +
                          Math.round(root.isSizingActive ? root.previewTargetHeight : root.normalHeight) + " px"
                    font.weight: Font.Bold
                    font.pixelSize: root.typeLabel
                    color: root.surfaceInk
                }
            }
        }
    }

    Component.onCompleted: {
        root._syncCommittedSizes()
    }
}

