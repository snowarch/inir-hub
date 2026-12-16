pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common
import qs.modules.common.functions
import qs.modules.shared.background.widgets
import qs.modules.silknir.core

// Desktop widget look for SiLKNiR via flags.sharedDesktop: true (plugin.json parts.widgetLook).
// Applies Silksong dark-glass tokens with zero blur, zero shaders and zero wallpaper sampling.
WidgetLook {
    id: look

    adaptsToWallpaper: false
    schemeInk: false
    legibleAlways: true
    shadowsBare: false
    unreadIsLight: false
    unreadInk: SilkStyle.colorSilk
    restBackdrop: SilkStyle.colorVoid
    inkLight: SilkStyle.colorSilk
    inkDark: SilkStyle.colorVoid

    editorial: false
    serifFamily: SilkStyle.fontBody
    function bodyFamily(widget: var): string { return SilkStyle.fontBody }
    function numbersFamily(widget: var): string { return SilkStyle.fontMono }
    function titleFamily(widget: var): string { return SilkStyle.fontDisplay }
    function titleWeight(widget: var): int { return Font.DemiBold }
    function labelWeight(widget: var): int { return Font.Medium }
    function labelTracking(pixelSize: real): real { return pixelSize * 0.06 }

    density: SilkStyle.density
    labelSize: SilkStyle.typeMeta
    metaSize: SilkStyle.typeFootnote
    valueSize: SilkStyle.typeMeta
    sheetTitleSize: SilkStyle.typeLabel
    tagSize: SilkStyle.typeFootnote
    metaCapitalization: Font.AllUppercase
    metaSpacing: 1

    controlInk: SilkStyle.colorSilk
    valueInk: SilkStyle.colorBone
    quietInk: SilkStyle.colorMute
    feedbackDuration: SilkStyle.feedbackDuration

    rowRadius: SilkStyle.radiusRow
    guideRadius: SilkStyle.radiusRow
    guideFill: SilkStyle.fillActive
    chipEdge: 1
    chipEdgeColor: SilkStyle.colorPanelBorder
    tagFill: SilkStyle.fillActive
    tagInk: SilkStyle.colorSilk
    tagHover: SilkStyle.fillHover
    onAccentContainer: SilkStyle.colorVoid
    pillRing: SilkStyle.colorPanelBorder
    pillRingWidth: 1

    glassPlates: false
    softDepth: false
    tileDepth: false
    flatFaces: true
    ornaments: false
    cardInset: SilkStyle.spaceMedium

    function rowFill(hovered: bool): color {
        return hovered ? SilkStyle.fillHover : SilkStyle.fillQuiet
    }
    function markRadius(size: real): real { return SilkStyle.radiusChip }
    function chipRadius(height: real): real { return SilkStyle.radiusChip }
    function chipInk(selected: bool): color {
        return selected ? SilkStyle.colorVoid : SilkStyle.colorSilk
    }
    function chipFill(selected: bool, hovered: bool): color {
        if (selected) return SilkStyle.colorAmber
        return hovered ? SilkStyle.fillHover : SilkStyle.fillQuiet
    }

    function controlRadius(widget: var): real { return SilkStyle.radiusRow }
    function cardRadius(widget: var): real { return SilkStyle.radiusPlate }
    function blurAvailable(widget: var): bool { return false }
    function readsRegion(widget: var): bool { return false }
    function plated(widget: var): bool {
        return SilkConfig.widgets && Boolean(widget?.widgetHasSurface)
            && (Number(widget?.backgroundOpacity ?? 0) > 0)
    }
    function plateColor(widget: var): color { return SilkStyle.colorPanelBase }
    function glassOver(backdrop: color): color { return SilkStyle.colorPanelDefault }

    function semanticSet(widget: var, role: string): var {
        switch (role) {
        case "secondary":
            return {
                color: SilkStyle.colorBone,
                onColor: SilkStyle.colorVoid,
                container: SilkStyle.surfaceHigh,
                onContainer: SilkStyle.colorSilk
            }
        case "tertiary":
            return {
                color: SilkStyle.colorMoss,
                onColor: SilkStyle.colorSilk,
                container: SilkStyle.containerOf(SilkStyle.colorMoss),
                onContainer: SilkStyle.colorSilk
            }
        case "warning":
        case "signal":
            return {
                color: SilkStyle.colorCrimson,
                onColor: SilkStyle.colorSilk,
                container: SilkStyle.containerOf(SilkStyle.colorCrimson),
                onContainer: SilkStyle.colorSilk
            }
        case "surface":
            return {
                color: SilkStyle.colorPanelDefault,
                onColor: SilkStyle.colorSilk,
                container: SilkStyle.colorPanelDefault,
                onContainer: SilkStyle.colorSilk
            }
        default:
            return {
                color: SilkStyle.colorAmber,
                onColor: SilkStyle.colorVoid,
                container: SilkStyle.fillActive,
                onContainer: SilkStyle.colorSilk
            }
        }
    }
}
