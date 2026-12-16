pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs
import qs.modules.common
import qs.modules.common.functions
import qs.modules.silknir.core

// Lightweight dark-glass plate with clean interlaced silk perimeter braid (no SilkCorner ornaments).
// Pure QtQuick.Shapes (CurveRenderer, 0 timers, 0 per-frame repaints): paths rebuild only on resize.
Item {
    id: root

    required property var surface

    readonly property int moveDuration: SilkStyle.revealDuration
    readonly property real strength: Math.max(0, Math.min(1, Number(root.surface?.surfaceOpacity ?? 0)))
    readonly property bool backed: SilkConfig.widgets && root.strength > 0.001
    readonly property real effectiveRadius: Number(root.surface?.surfaceRadius ?? SilkStyle.radiusPlate)
    readonly property bool selected: Boolean(root.surface?.widget?.editSelected ?? root.surface?.widget?.selected ?? false)
    readonly property bool hovered: Boolean(root.surface?.widget?.hovered ?? false)
    readonly property int dynamicDimPct: Math.max(0, Math.min(85, Number(Config.options?.background?.widgets?.dynamicOpacity ?? 0)))
    readonly property bool desktopCovered: Boolean(root.surface?.widget?.desktopHost?.covered ?? false)
    readonly property real effectiveAlphaPercent: {
        const base = SilkConfig.panelAlpha
        if (root.dynamicDimPct <= 0 || GlobalStates.widgetEditMode || root.selected || root.hovered)
            return base
        return root.desktopCovered ? Math.max(45, Math.round(base * (1.0 - root.dynamicDimPct / 100.0))) : base
    }
    readonly property color fillColor: SilkStyle.panelFill(root.effectiveAlphaPercent)
    readonly property color borderColor: root.selected ? SilkStyle.colorHaloActive : SilkStyle.colorPanelBorder
    readonly property color haloColor: root.selected ? SilkStyle.colorHaloActive : SilkStyle.colorHaloIdle

    readonly property int pad: 6
    readonly property int spanW: Math.max(0, Math.round(root.width))
    readonly property int spanH: Math.max(0, Math.round(root.height))
    readonly property bool useSilkBraid: root.spanW >= 44 && root.spanH >= 44
    readonly property real cornerR: Math.max(4, Math.min(root.effectiveRadius, Math.floor(Math.min(root.spanW, root.spanH) * 0.25)))

    function _fmt(v: real): string {
        return (Math.round(v * 10) / 10).toString()
    }

    // Build a clean double-strand interlaced silk weave between (x1,y1) and (x2,y2).
    // (nx, ny) is the inward unit normal; both strands enter and exit tangentially at 0 offset.
    function _buildEdge(x1: real, y1: real, x2: real, y2: real, nx: real, ny: real): var {
        const dx = x2 - x1
        const dy = y2 - y1
        const len = Math.hypot(dx, dy)
        if (len < 18) {
            const line = "M " + _fmt(x1) + " " + _fmt(y1) + " L " + _fmt(x2) + " " + _fmt(y2) + " "
            return { primary: line, secondary: "", nodes: "" }
        }

        const rawWaves = Math.max(2, Math.round(len / 56))
        const segs = (rawWaves % 2 === 0) ? rawWaves : (rawWaves + 1)
        const segLen = len / segs
        const ux = dx / len
        const uy = dy / len

        let p = "M " + _fmt(x1) + " " + _fmt(y1) + " "
        let s = "M " + _fmt(x1) + " " + _fmt(y1) + " "
        let n = ""

        const ampP = 1.15
        const ampS = 1.85

        for (let i = 0; i < segs; i++) {
            const t0 = i / segs
            const t1 = (i + 1) / segs
            const sx = x1 + dx * t0
            const sy = y1 + dy * t0
            const ex = x1 + dx * t1
            const ey = y1 + dy * t1
            const sign = (i % 2 === 0) ? 1.0 : -1.0

            const c1x = sx + ux * segLen * 0.33
            const c1y = sy + uy * segLen * 0.33
            const c2x = sx + ux * segLen * 0.67
            const c2y = sy + uy * segLen * 0.67

            p += "C " + _fmt(c1x + nx * ampP * sign) + " " + _fmt(c1y + ny * ampP * sign) + ", "
                + _fmt(c2x + nx * ampP * sign) + " " + _fmt(c2y + ny * ampP * sign) + ", "
                + _fmt(ex) + " " + _fmt(ey) + " "

            s += "C " + _fmt(c1x - nx * ampS * sign) + " " + _fmt(c1y - ny * ampS * sign) + ", "
                + _fmt(c2x - nx * ampS * sign) + " " + _fmt(c2y - ny * ampS * sign) + ", "
                + _fmt(ex) + " " + _fmt(ey) + " "

            if (len >= 84 && i === (segs / 2 - 1)) {
                const r = 1.5
                n += "M " + _fmt(ex + ux * r) + " " + _fmt(ey + uy * r)
                    + " L " + _fmt(ex + nx * r) + " " + _fmt(ey + ny * r)
                    + " L " + _fmt(ex - ux * r) + " " + _fmt(ey - uy * r)
                    + " L " + _fmt(ex - nx * r) + " " + _fmt(ey - ny * r) + " Z "
            }
        }
        return { primary: p, secondary: s, nodes: n }
    }

    // Clean rounded corner arc splicing the braided edges with zero corner ornaments
    function _buildCorner(cx: real, cy: real, ax: real, ay: real, bx: real, by: real): string {
        return "M " + _fmt(ax) + " " + _fmt(ay)
            + " Q " + _fmt(cx) + " " + _fmt(cy) + ", "
            + _fmt(bx) + " " + _fmt(by) + " "
    }

    readonly property var _paths: {
        const w = root.spanW
        const h = root.spanH
        if (!root.useSilkBraid)
            return { primary: "", secondary: "", nodes: "" }

        const ox = root.pad
        const oy = root.pad
        const r = root.cornerR

        const topE = root._buildEdge(ox + r, oy, ox + w - r, oy, 0, 1)
        const rightE = root._buildEdge(ox + w, oy + r, ox + w, oy + h - r, -1, 0)
        const bottomE = root._buildEdge(ox + w - r, oy + h, ox + r, oy + h, 0, -1)
        const leftE = root._buildEdge(ox, oy + h - r, ox, oy + r, 1, 0)

        const corners = root._buildCorner(ox, oy, ox, oy + r, ox + r, oy)
            + root._buildCorner(ox + w, oy, ox + w - r, oy, ox + w, oy + r)
            + root._buildCorner(ox + w, oy + h, ox + w, oy + h - r, ox + w - r, oy + h)
            + root._buildCorner(ox, oy + h, ox + r, oy + h, ox, oy + h - r)

        return {
            primary: topE.primary + rightE.primary + bottomE.primary + leftE.primary + corners,
            secondary: topE.secondary + rightE.secondary + bottomE.secondary + leftE.secondary,
            nodes: topE.nodes + rightE.nodes + bottomE.nodes + leftE.nodes
        }
    }

    // Primary dark-glass plate fill
    Rectangle {
        id: plateRect
        anchors.fill: parent
        visible: root.visible && root.backed
        radius: root.effectiveRadius
        color: root.fillColor
        border.width: root.useSilkBraid ? 0 : 1
        border.color: root.borderColor

        Behavior on color {
            enabled: root.visible && SilkConfig.motionEffective
            ColorAnimation { duration: root.moveDuration }
        }
    }

    // Interlaced silk perimeter braid (GPU vector curves, zero per-frame repaints)
    Loader {
        x: -root.pad
        y: -root.pad
        width: root.spanW + root.pad * 2
        height: root.spanH + root.pad * 2
        active: root.visible && root.backed && root.useSilkBraid

        sourceComponent: Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            layer.enabled: false

            ShapePath {
                strokeWidth: SilkConfig.haloEffective ? 2.8 : -1
                strokeColor: SilkConfig.haloEffective ? root.haloColor : "transparent"
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: root._paths.primary }
            }

            ShapePath {
                strokeWidth: 0.85
                strokeColor: ColorUtils.applyAlpha(root.borderColor, 0.50 * SilkStyle.ornamentOpacity)
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: root._paths.secondary }
            }

            ShapePath {
                strokeWidth: 1.25
                strokeColor: root.borderColor
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: root._paths.primary }
            }

            ShapePath {
                strokeWidth: -1
                strokeColor: "transparent"
                fillColor: ColorUtils.applyAlpha(root.borderColor, 0.82 * SilkStyle.ornamentOpacity)
                PathSvg { path: root._paths.nodes }
            }
        }
    }
}
