pragma ComponentBehavior: Bound

// The seek bar: a thick track, and over the played part a soft wave that rises with the music
// (cava-driven, uncovered by the knob as the track plays). A round knob marks the position; drag or click to seek.

import QtQuick
import QtQuick.Shapes
import qs.modules.common
import qs.modules.ii.kit
import "Spectrum.js" as Spectrum

Item {
    id: root

    property real position: 0
    property real length: 0
    property bool canSeek: false
    property bool playing: false
    property var points: []
    property real ceiling: 100
    signal seekRequested(real seconds)

    readonly property int samples: 64 // literal: points along the wave, smooth enough at this width
    readonly property int bands: 8 // literal: few broad bands, so it reads as one wave and not as bars
    readonly property var levels: Spectrum.levels(root.points, root.bands, root.ceiling)
    readonly property real stroke: 8 // literal: the track's thickness
    readonly property real knob: 16 // literal: the knob
    readonly property real amplitude: 18 // literal: how high the wave reaches above the track
    readonly property real pad: root.knob / 2
    readonly property real cy: root.height - root.knob / 2 - 2
    property real dragFraction: -1
    readonly property real fraction: root.dragFraction >= 0 ? root.dragFraction
        : (root.length > 0 ? Math.max(0, Math.min(1, root.position / root.length)) : 0)
    readonly property real progressX: root.pad + root.fraction * (root.width - root.pad * 2)

    // The wave keeps drifting while the track plays; each band eases toward cava (fast up, slow down),
    // so the shape flows instead of jumping between frames.
    property real phase: 0
    property var bandLevels: []
    FrameAnimation {
        running: root.visible && root.playing
        onTriggered: {
            root.phase = (root.phase + frameTime * 2.4) % (Math.PI * 200)
            const next = []
            for (let i = 0; i < root.bands; i++) {
                const cur = root.bandLevels[i] || 0
                const target = Math.sqrt(root.levels[i] || 0) // lift quiet parts so the wave stays visible
                const k = Math.min(1, frameTime * (target > cur ? 18 : 6))
                next.push(cur + (target - cur) * k)
            }
            root.bandLevels = next
        }
    }

    // Level at t in 0..1, cosine-blended between neighbouring bands: a smooth curve, no steps.
    function levelAt(t: real): real {
        const n = root.bandLevels.length
        if (n === 0) return 0
        const f = t * (n - 1), i = Math.floor(f), w = (1 - Math.cos((f - i) * Math.PI)) / 2
        return (root.bandLevels[i] || 0) * (1 - w) + (root.bandLevels[Math.min(n - 1, i + 1)] || 0) * w
    }

    // The wave is laid over the whole track and the knob uncovers it: bass shows first, highs come with the end.
    function wave(): var {
        const out = []
        const x0 = root.pad, span = Math.max(1, root.width - root.pad * 2), x1 = Math.max(x0 + 1, root.progressX)
        const live = root.playing ? 1 : 0.3
        const steps = Math.max(2, Math.ceil(root.samples * (x1 - x0) / span))
        out.push(Qt.point(x0, root.cy))
        for (let i = 0; i <= steps; i++) {
            const x = x0 + (x1 - x0) * i / steps
            const t = (x - x0) / span
            const s = Math.sin(t * 7 + root.phase) * 0.5 + 0.5 // a slow swell keeps it moving between beats
            const taper = Math.min(1, t * 25, (x1 - x) / 14) // ease out of the track's start and down into the knob
            const h = root.amplitude * taper * live * (0.25 * s + 0.75 * root.levelAt(t))
            out.push(Qt.point(x, root.cy - h))
        }
        out.push(Qt.point(x1, root.cy))
        return out
    }

    implicitHeight: 38

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        // The rest of the track, dim.
        ShapePath {
            strokeColor: Qt.alpha(SidebarStyle.text, 0.15)
            strokeWidth: root.stroke
            capStyle: ShapePath.RoundCap
            fillColor: "transparent"
            startX: root.pad; startY: root.cy
            PathLine { x: root.width - root.pad; y: root.cy }
        }
        // The wave over the played part, the same colour as the track so they read as one shape.
        ShapePath {
            strokeColor: "transparent"
            fillColor: SidebarStyle.accent
            PathPolyline { path: root.wave() }
        }
        // The played part of the track.
        ShapePath {
            strokeColor: SidebarStyle.accent
            strokeWidth: root.stroke
            capStyle: ShapePath.RoundCap
            fillColor: "transparent"
            startX: root.pad; startY: root.cy
            PathLine { x: Math.max(root.pad + 0.1, root.progressX); y: root.cy }
        }
    }
    Rectangle {
        visible: root.length > 0
        x: root.progressX - width / 2
        y: root.cy - height / 2
        width: root.knob
        height: root.knob
        radius: width / 2
        color: SidebarStyle.accent
        border.width: 3
        border.color: SidebarStyle.accentInk
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.canSeek && root.length > 0
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        preventStealing: true
        function at(x: real): real { return Math.max(0, Math.min(1, (x - root.pad) / Math.max(1, root.width - root.pad * 2))) }
        onPressed: mouse => root.dragFraction = at(mouse.x)
        onPositionChanged: mouse => { if (pressed) root.dragFraction = at(mouse.x) }
        onReleased: mouse => {
            root.seekRequested(at(mouse.x) * root.length)
            root.dragFraction = -1
        }
        onCanceled: root.dragFraction = -1
    }
}
