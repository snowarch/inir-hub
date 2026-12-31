pragma ComponentBehavior: Bound

import QtQuick
import "../state"

// Interactive seekable 5-family waveform scrubber for Voice Memos:
// Displays the recorded 48-peak waveform, fills played portion in accent color, renders a crisp
// playhead needle + hover seek guide, and emits `seekRequested(ratio)` on click!
Item {
    id: root

    property var peaks: []
    property real progress: 0 // 0..1 while playing
    property bool playing: false
    signal seekRequested(real ratio)

    implicitHeight: VoiceStyle.isAnsi ? 24 : 32

    readonly property var safePeaks: (root.peaks && root.peaks.length > 0)
        ? root.peaks
        : [0.15,0.28,0.42,0.30,0.55,0.68,0.45,0.24,0.62,0.78,0.50,0.35,0.22,0.48,0.70,0.58,0.36,0.26,0.44,0.64,0.52,0.30,0.20,0.38]

    Canvas {
        id: waveCanvas
        anchors.fill: parent

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        Component.onCompleted: requestPaint()

        Connections {
            target: root
            function onPeaksChanged(): void { waveCanvas.requestPaint() }
            function onProgressChanged(): void { waveCanvas.requestPaint() }
            function onPlayingChanged(): void { waveCanvas.requestPaint() }
        }
        Connections {
            target: scrubArea
            function onContainsMouseChanged(): void { waveCanvas.requestPaint() }
            function onMouseXChanged(): void { if (scrubArea.containsMouse) waveCanvas.requestPaint() }
        }

        function rgbaStr(c: color, a: real): string {
            return `rgba(${Math.round(c.r * 255)}, ${Math.round(c.g * 255)}, ${Math.round(c.b * 255)}, ${a})`
        }

        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            const src = root.safePeaks
            const count = Math.min(48, Math.max(20, Math.floor(width / (VoiceStyle.isIris ? 7 : 6))))
            const step = width / count
            const prog = root.playing ? Math.max(0, Math.min(1, root.progress)) : 0
            const hoverRatio = scrubArea.containsMouse ? Math.max(0, Math.min(1, scrubArea.mouseX / Math.max(1, width))) : -1

            const playedCol = rgbaStr(VoiceStyle.accent, 0.96)
            const hoverCol = rgbaStr(VoiceStyle.accent, 0.52)
            const idleCol = rgbaStr(VoiceStyle.muted, VoiceStyle.isAnsi ? 0.55 : 0.34)

            for (let i = 0; i < count; i++) {
                const idx = Math.min(src.length - 1, Math.floor(i * src.length / count))
                const v = Math.min(1.0, Math.max(0.14, Number(src[idx] || 0.16)))
                const frac = (i + 0.5) / count
                const isPlayed = root.playing && frac <= prog
                const isHover = !isPlayed && hoverRatio >= 0 && frac <= hoverRatio
                ctx.fillStyle = isPlayed ? playedCol : (isHover ? hoverCol : idleCol)

                if (VoiceStyle.isIris) {
                    const rows = 5
                    const rh = height / rows
                    const rad = Math.max(1.2, Math.min(step, rh) * 0.28)
                    const halfSpan = v * (rows / 2.0)
                    const mid = (rows - 1) / 2.0
                    for (let r = 0; r < rows; r++) {
                        if (Math.abs(r - mid) <= halfSpan) {
                            ctx.beginPath()
                            ctx.arc((i + 0.5) * step, (r + 0.5) * rh, rad, 0, Math.PI * 2)
                            ctx.fill()
                        }
                    }
                } else {
                    const bw = VoiceStyle.isNihil ? 2 : Math.max(2, step - 3)
                    const bh = Math.max(4, Math.round((height - 4) * v))
                    const bx = i * step + (step - bw) * 0.5
                    const by = (height - bh) * 0.5
                    ctx.fillRect(bx, by, bw, bh)
                }
            }

            // Crisp playhead needle
            if (root.playing) {
                const px = Math.round(prog * width)
                ctx.fillStyle = rgbaStr(VoiceStyle.accent, 1.0)
                ctx.fillRect(Math.max(0, Math.min(width - 2, px)), 1, 2, height - 2)
            }
            // Faint hover seek guide
            if (hoverRatio >= 0) {
                const hx = Math.round(hoverRatio * width)
                ctx.fillStyle = rgbaStr(VoiceStyle.text, 0.35)
                ctx.fillRect(hx, 2, 1, height - 4)
            }
        }
    }

    MouseArea {
        id: scrubArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            const ratio = Math.max(0, Math.min(1, mouse.x / Math.max(1, width)))
            root.seekRequested(ratio)
        }
    }
}
