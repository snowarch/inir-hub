pragma ComponentBehavior: Bound

import QtQuick
import "../state"

// Native 5-family live audio waveform visualizer with organic center-weighted bell envelope:
// - Material (ii): smooth expressive M3 rounded capsules
// - iRiS: Nothing-inspired circular LED dot-matrix VU meter
// - Waffle: crisp Fluent vertical segments
// - NiHiL: minimalist frosted hairline needles
// - ANSi: authentic monospace Unicode block meter (▁▂▃▄▅▆▇█)
Item {
    id: root

    property var bars: []
    property bool active: false
    property bool compact: false
    property bool processing: false
    property color tint: VoiceStyle.accent

    implicitHeight: root.compact ? 26 : 52
    implicitWidth: root.compact ? 128 : 280

    property real wavePhase: 0
    NumberAnimation on wavePhase {
        running: root.processing || root.active
        loops: Animation.Infinite
        from: 0
        to: Math.PI * 2
        duration: root.processing ? 900 : 1400
    }

    readonly property var safeBars: (root.bars && root.bars.length > 0)
        ? root.bars
        : [0.06,0.08,0.06,0.10,0.08,0.06,0.12,0.08,0.06,0.10,0.08,0.06,0.10,0.06,0.08,0.06]

    // Returns a sculpted 0..1 bar amplitude with smooth center bell curve & organic motion
    function barLevel(idx: int, total: int): real {
        const t = (idx + 0.5) / Math.max(1, total)
        // Smooth bell envelope: tallest in center, tapers gracefully toward edges
        const env = 0.28 + 0.72 * Math.sin(Math.PI * t)
        if (root.processing) {
            return Math.min(1.0, Math.max(0.14, env * (0.35 + 0.45 * Math.abs(Math.sin(root.wavePhase - idx * 0.45)))))
        }
        if (!root.active) return 0.14 * env
        const src = root.safeBars
        // Mirror samples around center so the waveform feels balanced & fluid
        const distFromCenter = Math.abs(t - 0.5) * 2.0
        const srcIdx = Math.max(0, Math.min(src.length - 1, Math.round((1.0 - distFromCenter) * (src.length - 1))))
        const raw = Math.min(1.0, Math.max(0.0, Number(src[srcIdx] || 0)))
        // Gentle non-linear compression so speech stays sculpted instead of hitting a flat ceiling
        const shaped = Math.pow(Math.min(1.0, raw * 1.15), 0.72)
        const ripple = 0.86 + 0.14 * Math.sin(root.wavePhase * 1.6 + idx * 0.85)
        return Math.min(1.0, Math.max(0.12, shaped * env * ripple))
    }

    // ANSi authentic monospace Unicode block VU meter
    Text {
        visible: VoiceStyle.isAnsi
        anchors.centerIn: parent
        text: {
            const glyphs = ["▁", "▂", "▃", "▄", "▅", "▆", "▇", "█"]
            const count = root.compact ? 14 : 24
            let out = ""
            for (let i = 0; i < count; i++) {
                const v = root.barLevel(i, count)
                out += glyphs[Math.min(7, Math.floor(v * 7.99))]
            }
            return `[${out}]`
        }
        textFormat: Text.PlainText
        color: (root.active || root.processing) ? root.tint : VoiceStyle.muted
        font.family: VoiceStyle.fontMono
        font.pixelSize: root.compact ? 13 : 18
        renderType: Text.NativeRendering
    }

    // iRiS Nothing LED dot-matrix VU meter
    Canvas {
        id: irisDots
        visible: VoiceStyle.isIris
        anchors.fill: parent
        onVisibleChanged: if (visible) requestPaint()
        Connections {
            target: root
            function onBarsChanged(): void { if (irisDots.visible) irisDots.requestPaint() }
            function onWavePhaseChanged(): void { if (irisDots.visible) irisDots.requestPaint() }
            function onActiveChanged(): void { if (irisDots.visible) irisDots.requestPaint() }
            function onProcessingChanged(): void { if (irisDots.visible) irisDots.requestPaint() }
        }
        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            const cols = root.compact ? 15 : 25
            const rows = root.compact ? 5 : 7
            const cw = width / cols
            const rh = height / rows
            const rad = Math.max(1.3, Math.min(cw, rh) * 0.30)
            const c = root.tint
            const dim = VoiceStyle.muted
            const litStr = `rgba(${Math.round(c.r*255)},${Math.round(c.g*255)},${Math.round(c.b*255)},0.96)`
            const offStr = `rgba(${Math.round(dim.r*255)},${Math.round(dim.g*255)},${Math.round(dim.b*255)},0.18)`
            const midRow = (rows - 1) / 2.0
            for (let i = 0; i < cols; i++) {
                const v = root.barLevel(i, cols)
                const halfSpan = v * (rows / 2.0)
                for (let r = 0; r < rows; r++) {
                    const lit = Math.abs(r - midRow) <= halfSpan
                    ctx.fillStyle = lit ? litStr : offStr
                    ctx.beginPath()
                    ctx.arc((i + 0.5) * cw, (r + 0.5) * rh, rad, 0, Math.PI * 2)
                    ctx.fill()
                }
            }
        }
    }

    // Material / Waffle / NiHiL organic center-mirrored capsule waveform
    Row {
        id: barWaveRow
        visible: !VoiceStyle.isAnsi && !VoiceStyle.isIris
        anchors.centerIn: parent
        spacing: VoiceStyle.isNihil ? 3 : (root.compact ? 4 : 4)
        readonly property int count: root.compact ? 15 : 25

        Repeater {
            model: barWaveRow.count
            delegate: Rectangle {
                required property int index
                readonly property real sample: root.barLevel(index, barWaveRow.count)
                anchors.verticalCenter: parent.verticalCenter
                width: VoiceStyle.isNihil ? 2 : (VoiceStyle.isWaffle ? 3 : (root.compact ? 3.5 : 4))
                height: Math.max(4, Math.round(root.height * sample))
                radius: VoiceStyle.isWaffle ? 1 : width / 2
                color: (root.active || root.processing) ? root.tint : VoiceStyle.muted
                opacity: (root.active || root.processing) ? (0.40 + 0.60 * sample) : 0.30

                Behavior on height {
                    enabled: VoiceStyle.motionEnabled
                    NumberAnimation { duration: 75; easing.type: Easing.OutQuad }
                }
            }
        }
    }
}
