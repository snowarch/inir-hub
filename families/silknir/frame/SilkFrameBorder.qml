pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.modules.common.functions
import qs.modules.silknir.core

// Organic interlaced silk perimeter border for SilkFrame and SilkBackdrop.
// Splices seamlessly into SilkCorner's L-arms (TL: +150h/+106v, BR: -150h/-106v) with zero
// disconnected arrowheads or flat lines. Pure QtQuick.Shapes (CurveRenderer, 0 timers, 0 per-frame repaints):
// SVG paths rebuild only when dimensions or showCorners change; color changes are GPU-only.
Item {
    id: root

    property color strokeColor: SilkStyle.colorPanelBorder
    property color haloColor: SilkStyle.colorHaloIdle
    property bool haloEnabled: false
    property bool showCorners: true
    property real ornamentOpacity: SilkStyle.ornamentOpacity

    readonly property int pad: 12
    readonly property int spanW: Math.max(0, Math.round(root.width))
    readonly property int spanH: Math.max(0, Math.round(root.height))
    readonly property int cornerH: root.showCorners ? Math.min(150, Math.floor(root.spanW * 0.34)) : 12
    readonly property int cornerV: root.showCorners ? Math.min(106, Math.floor(root.spanH * 0.34)) : 12
    readonly property int bevel: 10

    function _fmt(v: real): string {
        return (Math.round(v * 10) / 10).toString()
    }

    // Build an organic double-strand interlaced silk weave between (x1,y1) and (x2,y2).
    // (nx, ny) is the inward unit normal. Always enters and exits tangentially at 0 offset.
    function _buildEdge(x1: real, y1: real, x2: real, y2: real, nx: real, ny: real): var {
        const dx = x2 - x1
        const dy = y2 - y1
        const len = Math.hypot(dx, dy)
        if (len < 24) {
            return {
                primary: "M " + _fmt(x1) + " " + _fmt(y1) + " L " + _fmt(x2) + " " + _fmt(y2) + " ",
                secondary: "",
                nodes: ""
            }
        }

        // Choose an even number of half-waves so both strands always converge cleanly at the endpoints
        const rawWaves = Math.max(2, Math.round(len / 135))
        const segs = (rawWaves % 2 === 0) ? rawWaves : (rawWaves + 1)
        const segLen = len / segs
        const ux = dx / len
        const uy = dy / len

        let p = "M " + _fmt(x1) + " " + _fmt(y1) + " "
        let s = "M " + _fmt(x1) + " " + _fmt(y1) + " "
        let n = ""

        for (let i = 0; i < segs; i++) {
            const t0 = i / segs
            const t1 = (i + 1) / segs
            const tMid = (t0 + t1) * 0.5
            const sx = x1 + dx * t0
            const sy = y1 + dy * t0
            const ex = x1 + dx * t1
            const ey = y1 + dy * t1

            // Stronger organic silk swell near the corner junctions, calmer through the center
            const edgeProx = Math.max(0, 1.0 - Math.min(tMid, 1.0 - tMid) * 4.0)
            const ampP = 1.6 + 1.8 * edgeProx
            const ampS = 2.6 + 2.4 * edgeProx
            const sign = (i % 2 === 0) ? 1.0 : -1.0

            const c1x = sx + ux * segLen * 0.33
            const c1y = sy + uy * segLen * 0.33
            const c2x = sx + ux * segLen * 0.67
            const c2y = sy + uy * segLen * 0.67

            // Primary thread: gentle silk undulation
            p += "C " + _fmt(c1x + nx * ampP * sign) + " " + _fmt(c1y + ny * ampP * sign) + ", "
                + _fmt(c2x + nx * ampP * sign) + " " + _fmt(c2y + ny * ampP * sign) + ", "
                + _fmt(ex) + " " + _fmt(ey) + " "

            // Secondary counter-phase interlaced silk ribbon
            s += "C " + _fmt(c1x - nx * ampS * sign) + " " + _fmt(c1y - ny * ampS * sign) + ", "
                + _fmt(c2x - nx * ampS * sign) + " " + _fmt(c2y - ny * ampS * sign) + ", "
                + _fmt(ex) + " " + _fmt(ey) + " "

            // Delicate diamond silk knot at corner-adjacent weave crossings and center crossing
            const isJunction = (i === 0 || i === segs - 2 || i === (segs / 2 - 1))
            if (isJunction && i < segs - 1) {
                const r = 2.4
                n += "M " + _fmt(ex + ux * r) + " " + _fmt(ey + uy * r)
                    + " L " + _fmt(ex + nx * r) + " " + _fmt(ey + ny * r)
                    + " L " + _fmt(ex - ux * r) + " " + _fmt(ey - uy * r)
                    + " L " + _fmt(ex - nx * r) + " " + _fmt(ey - ny * r) + " Z "
            }
        }
        return { primary: p, secondary: s, nodes: n }
    }

    // Subtle organic beveled corner + inward silk curl for corners without SilkCorner (TR, BL, or all 4)
    function _buildSoftCorner(cx: real, cy: real, dxA: real, dyA: real, dxB: real, dyB: real): var {
        const b = root.bevel
        const ax = cx + dxA * b
        const ay = cy + dyA * b
        const bx = cx + dxB * b
        const by = cy + dyB * b
        const inX = (dxA + dxB)
        const inY = (dyA + dyB)
        const primary = "M " + _fmt(ax) + " " + _fmt(ay)
            + " Q " + _fmt(cx + inX * 2.5) + " " + _fmt(cy + inY * 2.5) + ", "
            + _fmt(bx) + " " + _fmt(by) + " "
        const secondary = "M " + _fmt(cx + dxA * (b + 14)) + " " + _fmt(cy + dyA * (b + 14))
            + " C " + _fmt(cx + dxA * 10 + inX * 8) + " " + _fmt(cy + dyA * 10 + inY * 8) + ", "
            + _fmt(cx + dxB * 10 + inX * 8) + " " + _fmt(cy + dyB * 10 + inY * 8) + ", "
            + _fmt(cx + dxB * (b + 14)) + " " + _fmt(cy + dyB * (b + 14)) + " "
        return { primary: primary, secondary: secondary }
    }

    readonly property var _paths: {
        const w = root.spanW
        const h = root.spanH
        if (w < 80 || h < 80)
            return { primary: "", secondary: "", nodes: "" }

        const ox = root.pad
        const oy = root.pad
        const ch = root.cornerH
        const cv = root.cornerV
        const b = root.bevel

        // 4 perimeter spans anchored directly to SilkCorner arm tips (TL & BR) and soft corners (TR & BL)
        const topE = root._buildEdge(ox + ch, oy, ox + w - b, oy, 0, 1)
        const rightE = root._buildEdge(ox + w, oy + b, ox + w, oy + h - cv, -1, 0)
        const bottomE = root._buildEdge(ox + w - ch, oy + h, ox + b, oy + h, 0, -1)
        const leftE = root._buildEdge(ox, oy + h - b, ox, oy + cv, 1, 0)

        const trC = root._buildSoftCorner(ox + w, oy, -1, 0, 0, 1)
        const blC = root._buildSoftCorner(ox, oy + h, 0, -1, 1, 0)

        let p = topE.primary + rightE.primary + bottomE.primary + leftE.primary + trC.primary + blC.primary
        let s = topE.secondary + rightE.secondary + bottomE.secondary + leftE.secondary + trC.secondary + blC.secondary
        const n = topE.nodes + rightE.nodes + bottomE.nodes + leftE.nodes

        if (!root.showCorners) {
            const tlC = root._buildSoftCorner(ox, oy, 1, 0, 0, 1)
            const brC = root._buildSoftCorner(ox + w, oy + h, -1, 0, 0, -1)
            p += tlC.primary + brC.primary
            s += tlC.secondary + brC.secondary
        }

        return { primary: p, secondary: s, nodes: n }
    }

    Loader {
        x: -root.pad
        y: -root.pad
        width: root.spanW + root.pad * 2
        height: root.spanH + root.pad * 2
        active: root.visible && root.spanW >= 80 && root.spanH >= 80

        sourceComponent: Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            layer.enabled: false

            // Optional 2 px translucent halo behind primary silk thread (off in eco / lowPower)
            ShapePath {
                strokeWidth: root.haloEnabled ? 3.4 : -1
                strokeColor: root.haloEnabled ? root.haloColor : "transparent"
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: root._paths.primary }
            }

            // Secondary interlaced counter-phase silk strand
            ShapePath {
                strokeWidth: 0.95
                strokeColor: ColorUtils.applyAlpha(root.strokeColor, 0.54 * root.ornamentOpacity)
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: root._paths.secondary }
            }

            // Primary continuous silk perimeter thread
            ShapePath {
                strokeWidth: 1.4
                strokeColor: root.strokeColor
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: root._paths.primary }
            }

            // Delicate diamond silk weave knots
            ShapePath {
                strokeWidth: -1
                strokeColor: "transparent"
                fillColor: ColorUtils.applyAlpha(root.strokeColor, 0.85 * root.ornamentOpacity)
                PathSvg { path: root._paths.nodes }
            }
        }
    }
}
