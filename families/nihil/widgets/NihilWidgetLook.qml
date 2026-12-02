pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common
import qs.modules.common.functions
import qs.modules.shared.background.widgets
import qs.modules.nihil.style

// Shared controls, guides and unfaced artwork follow NiHiL, not the active Material preset.
WidgetLook {
    id: look
    density: NihilStyle.scale
    tintedKeys: true
    readonly property color accent: NihilStyle.accent
    unreadIsLight: false
    unreadInk: NihilStyle.pictureInk
    restBackdrop: NihilStyle.background
    inkLight: NihilStyle.pictureInk
    inkDark: NihilStyle.pictureShade
    shadowsBare: true
    labelSize: NihilStyle.textBody
    metaSize: NihilStyle.textCaption
    valueSize: NihilStyle.textSmall
    sheetTitleSize: NihilStyle.textLarge
    metaCapitalization: Font.MixedCase
    metaSpacing: 0
    controlInk: NihilStyle.text
    valueInk: NihilStyle.textSecondary
    quietInk: NihilStyle.textSecondary
    feedbackDuration: NihilStyle.durationShort
    rowRadius: NihilStyle.radiusSmall
    tagFill: NihilStyle.fillPressed
    tagInk: NihilStyle.text
    tagSize: NihilStyle.textCaption
    guideRadius: NihilStyle.radiusCard
    guideFill: Qt.alpha(NihilStyle.accent, 0.12)
    softDepth: false
    tileDepth: false
    cardInset: NihilStyle.s(16)
    tagHover: NihilStyle.fillHover
    onAccentContainer: NihilStyle.accentText
    pillRing: NihilStyle.border
    pillRingWidth: 1

    function bodyFamily(widget: var): string { return NihilStyle.fontFamily }
    function numbersFamily(widget: var): string { return NihilStyle.fontFamily }
    function titleFamily(widget: var): string { return NihilStyle.titleFontFamily }
    function capitalization(widget: var): int { return Font.MixedCase }
    function caseOf(widget: var, text: string): string { return text }
    function labelTracking(pixelSize: real): real { return 0 }
    function rowFill(hovered: bool): color { return hovered ? NihilStyle.fillHover : NihilStyle.fill }
    function markRadius(size: real): real { return Math.min(NihilStyle.radiusSmall, Math.round(size / 3)) }
    function chipRadius(height: real): real { return Math.min(height / 2, NihilStyle.radiusSmall) }
    function chipInk(selected: bool): color { return selected ? NihilStyle.accentText : NihilStyle.text }
    function chipFill(selected: bool, hovered: bool): color {
        return selected ? NihilStyle.accent : hovered ? NihilStyle.fillHover : NihilStyle.fill
    }
    function plateByDefault(widget: var): bool { return !widget.bare || Boolean(widget.familyFaced) }
    function material(widget: var): string { return widget?.showBackground === false ? "clear" : "glass" }
    function plated(widget: var): bool {
        return widget.familyFaced ? widget.showBackground
            : widget.widgetHasSurface && (widget.backgroundOpacity > 0 || widget.effectiveBlur)
    }
    function controlRadius(widget: var): real { return NihilStyle.radiusSmall }
    function cardRadius(widget: var): real { return NihilStyle.radiusCard }
    function plateColor(widget: var): color { return NihilStyle.surface }
    function readsRegion(widget: var): bool { return !widget.showBackground }
    function blurAvailable(widget: var): bool { return !widget.familyFaced && Appearance.blurBackendFor("widgets", Appearance.blurTopology.unsupported) === "wallpaper" }
    function semanticSet(widget: var, role: string): var {
        if (role === "surface") return { color: NihilStyle.text, onColor: NihilStyle.background, container: NihilStyle.surface, onContainer: NihilStyle.text }
        const color = role === "signal" || role === "warning" ? NihilStyle.danger
            : role === "secondary" ? NihilStyle.highlightTint : NihilStyle.accent
        return { color: color, onColor: NihilStyle.accentText,
            container: ColorUtils.mix(NihilStyle.surface, color, 0.82), onContainer: NihilStyle.text }
    }
}
