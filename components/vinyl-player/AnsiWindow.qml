pragma ComponentBehavior: Bound

// Flagship ANSi terminal host for Vinyl Player: authentic box-drawing corner bezel honoring
// ansi.look.* (frame, title, titleAlign, stroke, letterCase, blur, opening, scanlines),
// live deck+playback telemetry in the top border, and keyboard hints in the bottom border.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.modules.common
import qs.services

PanelWindow {
    id: root

    property bool open: false
    property string tab: "lyrics"
    signal tabRequested(string name)
    signal closeRequested()

    readonly property string frameKind: Skin.ansiFrame
    readonly property bool hasBorder: root.frameKind !== "none"
    readonly property string titleStyle: String(Config.options?.ansi?.look?.title ?? "line")
    readonly property string titleAlign: String(Config.options?.ansi?.look?.titleAlign ?? "left")
    readonly property int strokeWidth: root.frameKind === "block" ? Math.max(3, Skin.ansiStroke + 2)
        : root.frameKind === "heavy" ? Math.max(2, Skin.ansiStroke + 1)
        : Skin.ansiStroke
    readonly property bool blurOn: FamilyStyle.glassy && Boolean(Config.options?.ansi?.look?.blur ?? true)
    readonly property real veilAlpha: Math.max(0, Math.min(0.55, Number(Config.options?.ansi?.board?.veil ?? 0.3)))
    readonly property bool showHints: Boolean(Config.options?.ansi?.board?.hints ?? true)
    readonly property real scanAmt: Appearance.effectsEnabled
        ? Math.max(0, Math.min(1, Number(Config.options?.ansi?.look?.scanlines ?? 0)))
        : 0
    readonly property string openAnim: {
        if (!FamilyStyle.motionEnabled) return "none"
        const raw = String(Config.options?.ansi?.look?.opening ?? "draw")
        return raw === "none" || raw === "fade" ? raw : "draw"
    }

    property real shownAmt: root.open ? 1 : 0
    Behavior on shownAmt {
        enabled: root.openAnim !== "none"
        NumberAnimation {
            duration: root.open ? Math.max(1, FamilyStyle.emergeDuration) : Math.max(1, FamilyStyle.recedeDuration)
            easing.type: root.open ? Easing.OutCubic : Easing.InCubic
        }
    }

    readonly property var safeArea: typeof FamilyStyle.insets === "function"
        ? FamilyStyle.insets(root.screen)
        : ({ left: 0, top: 0, right: 0, bottom: 0 })
    readonly property real gap: Math.round(12 * Math.max(0.75, FamilyStyle.density))
    readonly property real padL: (root.safeArea?.left ?? 0) + root.gap
    readonly property real padR: (root.safeArea?.right ?? 0) + root.gap
    readonly property real padT: (root.safeArea?.top ?? 0) + root.gap
    readonly property real padB: (root.safeArea?.bottom ?? 0) + root.gap
    readonly property int bandH: Math.max(18, Math.round(FamilyStyle.typeFootnote * 1.6))
    readonly property int capFont: Math.max(10, Math.round(FamilyStyle.typeFootnote))

    readonly property string tlChar: root.frameKind === "double" ? "╔"
        : root.frameKind === "heavy" ? "┏"
        : root.frameKind === "ascii" ? "+"
        : root.frameKind === "round" ? "╭" : "┌"
    readonly property string trChar: root.frameKind === "double" ? "╗"
        : root.frameKind === "heavy" ? "┓"
        : root.frameKind === "ascii" ? "+"
        : root.frameKind === "round" ? "╮" : "┐"
    readonly property string blChar: root.frameKind === "double" ? "╚"
        : root.frameKind === "heavy" ? "┗"
        : root.frameKind === "ascii" ? "+"
        : root.frameKind === "round" ? "╰" : "└"
    readonly property string brChar: root.frameKind === "double" ? "╝"
        : root.frameKind === "heavy" ? "┛"
        : root.frameKind === "ascii" ? "+"
        : root.frameKind === "round" ? "╯" : "┘"

    function dressTag(raw: string): string {
        const s = Skin.say(raw)
        if (root.titleStyle === "bracket") return `[ ${s} ]`
        if (root.titleStyle === "tab") return `│ ${s} │`
        if (root.titleStyle === "inverse") return ` ${s} `
        return s
    }

    readonly property string deckStatus: {
        const deckLabel = Skin.mediaStyle === "cd" ? Translation.tr("CD")
            : Skin.mediaStyle === "cassette" ? Translation.tr("Cassette")
            : Skin.mediaStyle === "minidisc" ? Translation.tr("MD")
            : Skin.mediaStyle === "reel" ? Translation.tr("Reel")
            : Translation.tr("Vinyl")
        const tabLabel = root.tab === "equalizer" ? Translation.tr("Equalizer") : Translation.tr("Lyrics")
        return Skin.say(`${deckLabel} · ${tabLabel}`)
    }

    visible: root.open || root.shownAmt > 0.01
    screen: GlobalStates.focusedScreen ?? GlobalStates.primaryScreen ?? Quickshell.screens[0] ?? null
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell:vinyl-player"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.open
        ? (PolkitService.active ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand)
        : WlrKeyboardFocus.None
    BackgroundEffect.blurRegion: CompositorService.blurRegions && root.blurOn && root.shownAmt > 0.2
        ? deckRegion : null
    mask: root.open ? null : deckRegion
    Region { id: deckRegion; item: revealBox }

    Rectangle {
        anchors.fill: parent
        color: FamilyStyle.scrim
        opacity: root.shownAmt * root.veilAlpha
        visible: opacity > 0.004

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            enabled: root.open
            onPressed: root.closeRequested()
        }
    }

    Item {
        id: deckHost
        readonly property int totalH: card.implicitHeight + root.bandH * 2
        readonly property point cardPos: Skin.placeCard(
            root.width, root.height,
            card.implicitWidth + 4, deckHost.totalH,
            root.padL, root.padR, root.padT, root.padB
        )
        width: card.implicitWidth + 4
        height: deckHost.totalH
        x: deckHost.cardPos.x
        y: deckHost.cardPos.y
        Behavior on x {
            enabled: root.open && root.shownAmt > 0.95 && FamilyStyle.motionEnabled
            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
        }
        Behavior on y {
            enabled: root.open && root.shownAmt > 0.95 && FamilyStyle.motionEnabled
            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
        }

        readonly property bool wiping: root.openAnim === "draw" && root.shownAmt < 0.995

        Item {
            id: revealBox
            width: deckHost.width
            height: deckHost.wiping ? Math.max(10, Math.round(deckHost.height * root.shownAmt)) : deckHost.height
            clip: deckHost.wiping
            opacity: root.openAnim === "fade" ? root.shownAmt : 1.0

            // Terminal ground plate sitting cleanly inside bezel midline
            Rectangle {
                anchors.fill: parent
                anchors.topMargin: Math.floor(root.bandH / 2)
                anchors.bottomMargin: Math.floor(root.bandH / 2)
                anchors.leftMargin: 3
                anchors.rightMargin: 3
                radius: Skin.cardRadius
                color: FamilyStyle.surface

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                }
            }

            // Left & right vertical terminal edges
            Rectangle {
                visible: root.hasBorder
                x: 3
                y: Math.floor(root.bandH / 2) + 4
                width: root.strokeWidth
                height: Math.max(0, deckHost.height - root.bandH - 8)
                color: FamilyStyle.accent
            }
            Rectangle {
                visible: root.hasBorder
                x: deckHost.width - 3 - root.strokeWidth
                y: Math.floor(root.bandH / 2) + 4
                width: root.strokeWidth
                height: Math.max(0, deckHost.height - root.bandH - 8)
                color: FamilyStyle.accent
            }
            // Inner hairline when double frame is active
            Rectangle {
                visible: root.frameKind === "double"
                anchors.fill: parent
                anchors.topMargin: Math.floor(root.bandH / 2) + root.strokeWidth + 2
                anchors.bottomMargin: Math.floor(root.bandH / 2) + root.strokeWidth + 2
                anchors.leftMargin: 3 + root.strokeWidth + 2
                anchors.rightMargin: 3 + root.strokeWidth + 2
                color: "transparent"
                border.width: 1
                border.color: FamilyStyle.border
            }

            // Top box-drawing header bezel: ╭─[ vinyl-player ]─────[ vinyl · lyrics ]─[x]─╮
            RowLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                y: 0
                height: root.bandH
                spacing: 4

                Text {
                    visible: root.hasBorder
                    text: root.tlChar
                    textFormat: Text.PlainText
                    color: FamilyStyle.accent
                    font.family: Skin.fontMain
                    font.pixelSize: root.capFont
                    font.weight: Font.Bold
                    renderType: Text.NativeRendering
                }

                Rectangle {
                    visible: root.hasBorder
                    Layout.preferredWidth: root.titleAlign === "left" ? 8 : 0
                    Layout.fillWidth: root.titleAlign !== "left"
                    Layout.minimumWidth: 8
                    Layout.alignment: Qt.AlignVCenter
                    implicitHeight: root.strokeWidth
                    color: FamilyStyle.accent
                }

                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: titleTxt.implicitWidth + (root.titleStyle === "inverse" ? 6 : 0)
                    implicitHeight: root.bandH
                    color: root.titleStyle === "inverse" ? FamilyStyle.accent : "transparent"

                    Text {
                        id: titleTxt
                        anchors.centerIn: parent
                        text: root.dressTag("vinyl-player")
                        textFormat: Text.PlainText
                        color: root.titleStyle === "inverse" ? FamilyStyle.inkOnAccent : FamilyStyle.accent
                        font.family: Skin.fontMain
                        font.pixelSize: root.capFont
                        font.weight: Font.Bold
                        renderType: Text.NativeRendering
                    }
                }

                Rectangle {
                    visible: root.hasBorder
                    Layout.fillWidth: true
                    Layout.minimumWidth: 8
                    Layout.alignment: Qt.AlignVCenter
                    implicitHeight: root.strokeWidth
                    color: FamilyStyle.accent
                }

                Text {
                    text: `[ ${root.deckStatus} ]`
                    textFormat: Text.PlainText
                    color: FamilyStyle.subtext
                    font.family: Skin.fontMain
                    font.pixelSize: root.capFont
                    renderType: Text.NativeRendering
                }

                MouseArea {
                    id: closeBtn
                    implicitWidth: closeLbl.implicitWidth + 4
                    implicitHeight: root.bandH
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.closeRequested()

                    Rectangle {
                        anchors.fill: parent
                        color: closeBtn.containsMouse ? FamilyStyle.accent : "transparent"
                    }
                    Text {
                        id: closeLbl
                        anchors.centerIn: parent
                        text: "[x]"
                        textFormat: Text.PlainText
                        color: closeBtn.containsMouse ? FamilyStyle.inkOnAccent : FamilyStyle.subtext
                        font.family: Skin.fontMain
                        font.pixelSize: root.capFont
                        font.weight: Font.Bold
                        renderType: Text.NativeRendering
                    }
                }

                Text {
                    visible: root.hasBorder
                    text: root.trChar
                    textFormat: Text.PlainText
                    color: FamilyStyle.accent
                    font.family: Skin.fontMain
                    font.pixelSize: root.capFont
                    font.weight: Font.Bold
                    renderType: Text.NativeRendering
                }
            }

            // Card content inside bezel
            PlayerCard {
                id: card
                x: 2
                y: root.bandH
                width: card.implicitWidth
                height: card.implicitHeight
                tab: root.tab
                focus: true
                Component.onCompleted: card.revealed = Qt.binding(() => root.open)
                onTabRequested: name => root.tabRequested(name)
                onCloseRequested: root.closeRequested()
            }

            // Bottom box-drawing footer bezel with keybind hints
            RowLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: root.bandH
                spacing: 5

                Text {
                    visible: root.hasBorder
                    text: root.blChar
                    textFormat: Text.PlainText
                    color: FamilyStyle.accent
                    font.family: Skin.fontMain
                    font.pixelSize: root.capFont
                    font.weight: Font.Bold
                    renderType: Text.NativeRendering
                }

                Rectangle {
                    visible: root.hasBorder
                    Layout.fillWidth: true
                    Layout.minimumWidth: 8
                    Layout.alignment: Qt.AlignVCenter
                    implicitHeight: root.strokeWidth
                    color: FamilyStyle.accent
                }

                Text {
                    visible: root.showHints
                    text: Skin.say("space play/pause  ←/→ ±5s  esc close")
                    textFormat: Text.PlainText
                    color: FamilyStyle.textTertiary
                    font.family: Skin.fontMain
                    font.pixelSize: root.capFont
                    renderType: Text.NativeRendering
                }

                Rectangle {
                    visible: root.hasBorder
                    Layout.fillWidth: true
                    Layout.minimumWidth: 8
                    Layout.alignment: Qt.AlignVCenter
                    implicitHeight: root.strokeWidth
                    color: FamilyStyle.accent
                }

                Text {
                    visible: root.hasBorder
                    text: root.brChar
                    textFormat: Text.PlainText
                    color: FamilyStyle.accent
                    font.family: Skin.fontMain
                    font.pixelSize: root.capFont
                    font.weight: Font.Bold
                    renderType: Text.NativeRendering
                }
            }

            // Optional subtle CRT scanline texture honoring ansi.look.scanlines
            Canvas {
                anchors.fill: parent
                visible: root.scanAmt > 0.02
                opacity: root.scanAmt * 0.18
                onWidthChanged: if (visible) requestPaint()
                onHeightChanged: if (visible) requestPaint()
                onVisibleChanged: if (visible) requestPaint()
                onPaint: {
                    const ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    ctx.fillStyle = String(FamilyStyle.scrim)
                    for (let y = 0; y < height; y += 3) ctx.fillRect(0, y, width, 1)
                }
            }
        }

        // Accent draw-pen cursor bar during ANSi wipe reveal
        Rectangle {
            visible: deckHost.wiping && root.shownAmt > 0.02
            x: 4
            y: Math.max(0, revealBox.height - 2)
            width: Math.max(0, deckHost.width - 8)
            height: 2
            color: FamilyStyle.accent
        }
    }
}
