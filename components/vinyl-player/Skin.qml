pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common
import qs.modules.ii.kit
import qs.modules.iris.style
import qs.modules.waffle.looks
import qs.services

// Design tokens and persisted layout preferences for Vinyl Player across all 5 official iNiR families:
// Material (ii), iRiS, Waffle (Lattice), NiHiL (FamilyStyle), and ANSi (FamilyStyle + ansi.look.*).
Singleton {
    id: skin

    readonly property string family: Plugins.active || String(Config.options?.panelFamily ?? "ii")
    readonly property bool iris: skin.family === "iris"
    readonly property bool waffle: skin.family === "waffle"
    readonly property bool nihil: skin.family === "nihil"
    readonly property bool ansi: skin.family === "ansi"
    readonly property bool material: !skin.iris && !skin.waffle && !skin.nihil && !skin.ansi

    readonly property var validPositions: [
        "top-left", "top-center", "top-right",
        "center",
        "bottom-left", "bottom-center", "bottom-right"
    ]
    readonly property var validMediaStyles: ["vinyl", "cd", "cassette", "minidisc", "reel"]

    FileView {
        id: prefsFile
        path: Directories.pluginFile("vinyl-player")
        watchChanges: true
        atomicWrites: false
        onFileChanged: prefsFile.reload()
        onAdapterUpdated: prefsFile.writeAdapter()
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) prefsFile.writeAdapter() }
        JsonAdapter {
            id: prefs
            property string position: "auto"
            property string mediaStyle: "vinyl"
        }
    }

    readonly property string mediaStyle: skin.validMediaStyles.includes(prefs.mediaStyle) ? prefs.mediaStyle : "vinyl"

    function setMediaStyle(styleName: string): void {
        const clean = String(styleName ?? "").trim().toLowerCase()
        if (skin.validMediaStyles.includes(clean)) {
            prefs.mediaStyle = clean
        } else if (clean === "next" || clean === "cycle") {
            skin.cycleMediaStyle()
        }
    }

    function cycleMediaStyle(): void {
        const idx = skin.validMediaStyles.indexOf(skin.mediaStyle)
        prefs.mediaStyle = skin.validMediaStyles[(idx + 1) % skin.validMediaStyles.length]
    }

    readonly property string position: skin.validPositions.includes(prefs.position) ? prefs.position : "auto"
    readonly property string defaultPosition: skin.material ? "top-left"
        : (skin.waffle && !Lattice.barBottom) ? "top-left"
        : "bottom-left"
    readonly property string effectivePosition: skin.position === "auto" ? skin.defaultPosition : skin.position

    function setPosition(pos: string): void {
        const clean = String(pos ?? "").trim().toLowerCase()
        if (clean === "auto" || skin.validPositions.includes(clean)) {
            prefs.position = clean
        } else if (clean === "next" || clean === "cycle") {
            skin.cyclePosition()
        }
    }

    function cyclePosition(): void {
        const idx = skin.validPositions.indexOf(skin.effectivePosition)
        prefs.position = skin.validPositions[(idx + 1) % skin.validPositions.length]
    }

    // Computes clamped top-left (x, y) inside the safe area for any of the 7 anchor positions.
    function placeCard(viewW: real, viewH: real, itemW: real, itemH: real, padL: real, padR: real, padT: real, padB: real): point {
        const pos = skin.effectivePosition
        const minX = Math.round(padL)
        const maxX = Math.max(minX, Math.round(viewW - padR - itemW))
        const midX = Math.max(minX, Math.min(maxX, Math.round(padL + (viewW - padL - padR - itemW) / 2)))
        const minY = Math.round(padT)
        const maxY = Math.max(minY, Math.round(viewH - padB - itemH))
        const midY = Math.max(minY, Math.min(maxY, Math.round(padT + (viewH - padT - padB - itemH) / 2)))

        const x = pos.endsWith("-right") ? maxX
            : (pos.endsWith("-center") || pos === "center") ? midX
            : minX
        const y = pos.startsWith("top-") ? minY
            : pos === "center" ? midY
            : maxY
        return Qt.point(x, y)
    }

    readonly property string ansiFrame: String(Config.options?.ansi?.look?.frame ?? "round")
    readonly property string ansiCase: String(Config.options?.ansi?.look?.letterCase ?? "lower")
    readonly property int ansiStroke: Math.max(1, Math.min(4, Math.round(Number(Config.options?.ansi?.look?.stroke ?? 0)) || 1))

    function say(text: string): string {
        const s = String(text ?? "")
        if (!skin.ansi) return s
        if (skin.ansiCase === "upper") return s.toUpperCase()
        if (skin.ansiCase === "lower") return s.toLowerCase()
        return s
    }

    // Typography per family
    readonly property string fontMain: skin.ansi ? FamilyStyle.fontMain
        : skin.waffle ? Lattice.font
        : skin.nihil ? FamilyStyle.fontMain
        : Appearance.font.family.main
    readonly property string fontNumbers: skin.ansi ? FamilyStyle.fontMain
        : skin.waffle ? Lattice.mono
        : skin.nihil ? FamilyStyle.fontNumbers
        : Appearance.font.family.numbers

    // Ink and interactive tones
    readonly property color text: skin.iris ? IrisStyle.text
        : skin.waffle ? Lattice.text
        : (skin.nihil || skin.ansi) ? FamilyStyle.text
        : SidebarStyle.text
    readonly property color subtext: skin.iris ? IrisStyle.textSecondary
        : skin.waffle ? Lattice.textSecondary
        : (skin.nihil || skin.ansi) ? FamilyStyle.subtext
        : SidebarStyle.subtext
    // Keep Material's softer accent under iRiS; honour each other family's native accent.
    readonly property color accent: skin.waffle ? Lattice.accent
        : (skin.nihil || skin.ansi) ? FamilyStyle.accent
        : SidebarStyle.accent
    readonly property color accentInk: skin.waffle ? Lattice.accentInk
        : (skin.nihil || skin.ansi) ? FamilyStyle.inkOnAccent
        : SidebarStyle.accentInk
    readonly property color plate: skin.iris ? IrisStyle.fill
        : skin.waffle ? Lattice.fill
        : (skin.nihil || skin.ansi) ? FamilyStyle.fill
        : SidebarStyle.plate
    readonly property color plateHover: skin.iris ? IrisStyle.fillHover
        : skin.waffle ? Lattice.fillHover
        : (skin.nihil || skin.ansi) ? FamilyStyle.fillHover
        : SidebarStyle.plateHover
    readonly property color ripple: skin.iris ? IrisStyle.fillActive
        : skin.waffle ? Lattice.fillPressed
        : (skin.nihil || skin.ansi) ? FamilyStyle.fillActive
        : Appearance.colors.colLayer2Active
    readonly property color outline: skin.iris ? IrisStyle.hairline
        : skin.waffle ? Lattice.divider
        : (skin.nihil || skin.ansi) ? FamilyStyle.border
        : Appearance.colors.colOutlineVariant
    readonly property color secondLight: skin.waffle ? Lattice.bloomNear
        : (skin.nihil || skin.ansi) ? FamilyStyle.secondaryAccent
        : Appearance.colors.colTertiary
    readonly property color thirdLight: skin.waffle ? Lattice.bloomFar
        : Appearance.colors.colSecondary

    // Record disc surface & center label
    readonly property color record: skin.iris ? IrisStyle.surfaceHighestOpaque
        : skin.waffle ? Lattice.panel
        : (skin.nihil || skin.ansi) ? FamilyStyle.surfaceHigh
        : Appearance.colors.colLayer4
    readonly property color recordGroove: skin.iris ? IrisStyle.surfaceOpaque
        : skin.waffle ? Lattice.canvas
        : (skin.nihil || skin.ansi) ? FamilyStyle.bodySurface
        : Appearance.colors.colLayer0

    readonly property real radiusSmall: skin.ansi ? 0
        : skin.iris ? IrisStyle.radiusSmall
        : skin.waffle ? Lattice.radiusControl
        : skin.nihil ? FamilyStyle.radiusTile
        : SidebarStyle.radiusSmall

    // Material global style surface resolution
    readonly property string style: Appearance.globalStyle
    readonly property bool glass: Boolean(Appearance.auroraEverywhere) // aurora, angel and shadow
    readonly property color cardColor: Appearance.zzzEverywhere ? Appearance.zzz.chrome
        : Appearance.regaliaEverywhere ? "transparent"
        : Appearance.editorialEverywhere ? Appearance.editorial.paper
        : Appearance.inirEverywhere ? Appearance.inir.colLayer0
        : style === "cards" ? Appearance.colors.colLayer1 : Appearance.colors.colLayer0
    readonly property real borderWidth: Appearance.shadowEverywhere ? Appearance.shadowStyle.edgeWidth
        : Appearance.regaliaEverywhere ? 0
        : Appearance.angelEverywhere ? Appearance.angel.panelBorderWidth : 1
    readonly property color borderColor: Appearance.shadowEverywhere ? Appearance.shadowStyle.colEdge
        : Appearance.zzzEverywhere ? Appearance.zzz.hairline
        : Appearance.angelEverywhere ? Appearance.angel.colPanelBorder
        : Appearance.inirEverywhere ? Appearance.inir.colBorder
        : Appearance.colors.colLayer0Border
    readonly property real cardRadius: skin.ansi ? (skin.ansiFrame === "round" ? Math.min(FamilyStyle.radiusPanel, 8) : 0)
        : skin.iris ? IrisStyle.surfaceRadius("panels", IrisStyle.radiusPanel)
        : skin.waffle ? Lattice.radiusPanel
        : skin.nihil ? FamilyStyle.radiusCard
        : Appearance.zzzEverywhere ? Appearance.zzz.panelRadius
        : Appearance.regaliaEverywhere ? Appearance.regalia.panelRadius
        : Appearance.angelEverywhere ? Appearance.angel.roundingNormal
        : Appearance.inirEverywhere ? Appearance.inir.roundingNormal
        : Appearance.shadowEverywhere ? Appearance.rounding.normal
        : Appearance.rounding.large

    // Styles with crisp or terminal shapes keep small/zero corners where rounder styles draw pills.
    readonly property bool squared: skin.ansi || (skin.material && Boolean(Appearance.inirEverywhere
        || Appearance.zzzEverywhere || Appearance.angelEverywhere
        || Appearance.regaliaEverywhere || Appearance.editorialEverywhere))
    readonly property real pill: skin.ansi ? 0 : (skin.squared ? skin.radiusSmall : Appearance.rounding.full)
    readonly property real button: skin.ansi ? 0 : (skin.squared ? skin.radiusSmall : Appearance.rounding.normal)
}
