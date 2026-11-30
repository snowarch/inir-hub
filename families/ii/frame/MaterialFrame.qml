pragma Singleton
import QtQuick
import Quickshell
import qs.modules.common

// One owner for Material's framed mode. The content windows report their live
// geometry; the frame paints it once and owns every exclusive zone.
QtObject {
    id: root

    readonly property bool supported: !(Config.options?.material?.bar?.vertical ?? false)
        && (Config.options?.material?.bar?.appearanceStyle ?? "classic") === "m3"
    readonly property bool active: supported && (Config.options?.material?.framed ?? false)
    readonly property var options: Config.options?.material?.frame ?? ({})
    readonly property real band: Math.round(Math.max(2, Math.min(40, Number(options.width ?? 8))) * Appearance.fontSizeScale)
    readonly property real curve: Math.max(0, Math.min(64, Number(options.radius ?? 24))) * Appearance.fontSizeScale
    readonly property real join: Math.max(0, Math.min(64, Number(options.joinRadius ?? 28))) * Appearance.fontSizeScale
    readonly property bool groupedBar: options.groupedBar ?? true
    readonly property bool reserveSpace: options.reserveSpace ?? true
    readonly property real notchRadius: Math.max(0, Math.min(64, Number(Config.options?.material?.dock?.notchRadius ?? 24))) * Appearance.fontSizeScale
    readonly property real notchJoin: Math.max(0, Math.min(64, Number(Config.options?.material?.dock?.notchJoin ?? 28))) * Appearance.fontSizeScale
    readonly property color fill: Appearance.colors.colLayer0
    readonly property string barEdge: Config.options?.material?.bar?.bottom ? "bottom" : "top"
    readonly property string dockEdge: {
        const requested = Config.options?.material?.dock?.position ?? "bottom"
        // A conflicting saved placement must not put two interactive surfaces
        // on top of each other. Keep the requested placement for non-framed mode.
        return root.active && requested === root.barEdge
            && (Config.options?.enabledPanels ?? []).includes("iiBar")
            ? (requested === "top" ? "bottom" : "top") : requested
    }
    readonly property string dockStyle: root.active ? "m3" : (Config.options?.material?.dock?.style ?? "panel")

    property var frames: ({})
    property var bars: ({})
    property var docks: ({})

    function register(kind: string, output: string, panel: var): void {
        if (!output.length) return
        const next = Object.assign({}, root[kind])
        next[output] = panel
        root[kind] = next
    }

    function unregister(kind: string, output: string, panel: var): void {
        if (root[kind][output] !== panel) return
        const next = Object.assign({}, root[kind])
        delete next[output]
        root[kind] = next
    }

    function readyOn(output: string): bool {
        return !root.active || (root.frames[output]?.backingWindowVisible ?? false)
    }
}
