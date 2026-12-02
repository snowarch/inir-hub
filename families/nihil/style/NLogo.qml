import QtQuick

// NiHiL's mark: a dark disc and the light caught along its lower limb, the sheet's horizon in small.
// `ink` paints the whole mark in one colour, for a mark on a solid plate (an accent key) where the light's own colours
// would sink into the plate.
Canvas {
    id: root

    property real size: NihilStyle.s(20)
    // Kept for callers that paint the mark over a surface of their own.
    property color body: "transparent"
    property color ink: "transparent"

    implicitWidth: root.size
    implicitHeight: root.size
    width: root.size
    height: root.size
    readonly property var colors: [NihilStyle.highlight, NihilStyle.highlightTint, NihilStyle.outline, root.ink]
    onColorsChanged: root.requestPaint()
    onPaint: {
        const ctx = root.getContext("2d")
        const c = root.width / 2, r = root.width * 0.36
        const inked = root.ink.a > 0
        ctx.reset()
        ctx.lineCap = "round"
        ctx.lineWidth = Math.max(1, root.width * 0.075)
        ctx.globalAlpha = inked ? 0.42 : 1
        ctx.strokeStyle = inked ? root.ink : NihilStyle.outline
        ctx.beginPath()
        ctx.arc(c, c, r, 0, Math.PI * 2)
        ctx.stroke()
        ctx.globalAlpha = 1
        let limb = root.ink
        if (!inked) {
            limb = ctx.createLinearGradient(c - r, 0, c + r, 0)
            limb.addColorStop(0, String(NihilStyle.highlight))
            limb.addColorStop(1, String(NihilStyle.highlightTint))
        }
        ctx.lineWidth = Math.max(1.4, root.width * 0.11)
        ctx.strokeStyle = limb
        ctx.beginPath()
        ctx.arc(c, c, r, Math.PI * 0.14, Math.PI * 0.86)
        ctx.stroke()
    }
}
