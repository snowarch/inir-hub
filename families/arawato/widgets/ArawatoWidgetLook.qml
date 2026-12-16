pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.shared.background.widgets
import qs.modules.arawato.style

WidgetLook {
    id: root

    readonly property string widgetVariant: String(ArawatoStyle.cfg?.widgets?.variant ?? "tui")
    readonly property bool isTuiVariant: root.widgetVariant !== "standard"
    readonly property string tuiFontStack: "JetBrainsMono Nerd Font, JetBrains Mono, " + ArawatoStyle.fontUi

    adaptsToWallpaper: false
    schemeInk: true
    legibleAlways: false
    shadowsBare: false
    unreadIsLight: false
    unreadInk: ArawatoStyle.bone
    restBackdrop: ArawatoStyle.carbon
    inkLight: ArawatoStyle.bone
    inkDark: ArawatoStyle.bone

    editorial: false
    function bodyFamily(widget: var): string { return root.isTuiVariant ? root.tuiFontStack : ArawatoStyle.fontUi }
    function numbersFamily(widget: var): string { return root.isTuiVariant ? root.tuiFontStack : ArawatoStyle.fontDisplay }
    function titleFamily(widget: var): string { return root.isTuiVariant ? root.tuiFontStack : ArawatoStyle.fontUi }
    function titleWeight(widget: var): int { return root.isTuiVariant ? Font.Bold : Font.DemiBold }
    function titleTracking(widget: var): real { return root.isTuiVariant ? 0.6 : 0 }
    function capitalization(widget: var): int { return root.isTuiVariant ? Font.AllUppercase : Font.MixedCase }

    controlInk: ArawatoStyle.bone
    valueInk: ArawatoStyle.bone
    quietInk: ArawatoStyle.mute
    rowRadius: Math.max(0, ArawatoStyle.corners)
    tintedKeys: false
    chipEdge: 1
    chipEdgeColor: ArawatoStyle.dim
    tagFill: ArawatoStyle.graphiteActive
    tagInk: ArawatoStyle.bone
    guideRadius: Math.max(0, ArawatoStyle.corners)
    guideFill: ArawatoStyle.neonGlow

    function chipRadius(height: real): real { return Math.max(0, ArawatoStyle.corners) }
    function chipInk(selected: bool): color { return selected ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone }
    function chipFill(selected: bool, hovered: bool): color {
        return selected ? ArawatoStyle.crimson : (hovered ? ArawatoStyle.graphiteHover : ArawatoStyle.carbon)
    }

    glassPlates: false
    softDepth: false
    tileDepth: false
    flatFaces: true
    ornaments: false
    pillRing: ArawatoStyle.dim
    pillRingWidth: 1

    function plateByDefault(widget: var): bool {
        const key = String(widget?.configEntryName ?? "")
        if (key.startsWith("custom.")) return false
        if (key === "lyrics") return String(ArawatoStyle.cfg?.widgets?.lyricsVariant ?? "floating") === "tui"
        return !Boolean(widget?.bare)
    }

    function controlRadius(widget: var): real { return Math.max(0, ArawatoStyle.corners) }
    function cardRadius(widget: var): real { return Math.max(0, ArawatoStyle.corners) }
    function blurAvailable(widget: var): bool { return false }
    function plated(widget: var): bool { return widget.widgetHasSurface }
    function plateColor(widget: var): color { return ArawatoStyle.panelSurface }

    function semanticSet(widget: var, role: string): var {
        switch (role) {
        case "secondary":
            return {
                color: ArawatoStyle.bone,
                onColor: ArawatoStyle.carbon,
                container: ArawatoStyle.graphite,
                onContainer: ArawatoStyle.bone
            }
        case "tertiary":
            return {
                color: ArawatoStyle.crimsonDim,
                onColor: ArawatoStyle.bone,
                container: ArawatoStyle.graphiteActive,
                onContainer: ArawatoStyle.bone
            }
        case "warning":
        case "signal":
            return {
                color: "#FF3B4E", // literal: arawato TUI danger signal token
                onColor: ArawatoStyle.bone,
                container: ArawatoStyle.graphiteActive,
                onContainer: ArawatoStyle.bone
            }
        case "surface":
            return {
                color: ArawatoStyle.mute,
                onColor: ArawatoStyle.carbon,
                container: ArawatoStyle.panelSurface,
                onContainer: ArawatoStyle.bone
            }
        default:
            return {
                color: ArawatoStyle.crimson,
                onColor: ArawatoStyle.inkOnAccent,
                container: ArawatoStyle.graphiteActive,
                onContainer: ArawatoStyle.bone
            }
        }
    }
}
