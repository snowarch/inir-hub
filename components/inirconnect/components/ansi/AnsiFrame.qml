pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common
import qs.modules.common.functions
import "../../state"

// Faithful ANSi-style terminal frame using public FamilyStyle + Config.options tokens.
// Supports all 8 ANSi border kinds (round, light, heavy, double, dashed, ascii, block, none),
// all 5 title styles (line, tab, bracket, inverse, plain), titleAlign, and broken-line tags.
Item {
    id: root

    property string title: ""
    property string status: ""
    property string footer: ""
    property string footerRight: ""
    property bool focused: false
    property bool ground: false
    property bool rawTitle: false
    property color groundColor: ConnectStyle.surface
    property color lineColor: root.focused ? ConnectStyle.accent : ConnectStyle.border
    property color titleColor: root.focused ? ConnectStyle.accent : ConnectStyle.subtext
    property int padX: 10
    property int padY: 6
    default property alias content: body.data

    readonly property string frameKind: String(Config.options?.ansi?.look?.frame ?? "round")
    readonly property string titleKind: String(Config.options?.ansi?.look?.title ?? "line")
    readonly property string titleSide: String(Config.options?.ansi?.look?.titleAlign ?? "left")
    readonly property bool bare: root.frameKind === "none"
    readonly property int baseStroke: Math.max(1, Math.min(4, Math.round(Number(Config.options?.ansi?.look?.stroke ?? 0)) || 1))
    readonly property int rowH: Math.max(16, Math.round(ConnectStyle.typeCaption * 1.45))
    readonly property int colW: Math.max(7, Math.round(ConnectStyle.typeCaption * 0.62))
    readonly property int topSpace: root.bare ? (root.title.length > 0 || root.status.length > 0 ? root.rowH : 0) : root.rowH
    readonly property int bottomSpace: root.bare ? (root.footer.length > 0 || root.footerRight.length > 0 ? root.rowH : 0) : root.rowH
    readonly property int sideInset: root.bare ? Math.round(root.padX * 0.6) : root.padX + root.baseStroke + 2
    readonly property int topInset: root.topSpace + root.padY
    readonly property int bottomInset: root.bottomSpace + root.padY

    readonly property color inverseInk: {
        const under = Qt.alpha(root.groundColor, 1)
        return ColorUtils.contrastRatio(under, root.lineColor) >= ColorUtils.contrastRatio(root.titleColor, root.lineColor)
            ? under
            : root.titleColor
    }

    implicitHeight: body.implicitHeight + root.topInset + root.bottomInset

    Rectangle {
        anchors.fill: parent
        visible: root.ground
        radius: root.frameKind === "round" ? ConnectStyle.radiusPanel : 0
        color: root.groundColor
    }

    Canvas {
        id: borderCanvas
        anchors.fill: parent
        visible: !root.bare
        antialiasing: root.frameKind === "round"

        readonly property int bw: Math.round(width)
        readonly property int bh: Math.round(height)
        readonly property int r: root.frameKind === "round" ? Math.min(ConnectStyle.radiusPanel, Math.floor(Math.min(width, height) / 4)) : 0
        readonly property real padLine: Math.floor(root.rowH / 2)

        function repaintBorder(): void {
            if (visible && width > 4 && height > 4)
                requestPaint()
        }

        onWidthChanged: repaintBorder()
        onHeightChanged: repaintBorder()
        onVisibleChanged: repaintBorder()

        Connections {
            target: root
            function onFrameKindChanged(): void { borderCanvas.repaintBorder() }
            function onTitleKindChanged(): void { borderCanvas.repaintBorder() }
            function onTitleSideChanged(): void { borderCanvas.repaintBorder() }
            function onLineColorChanged(): void { borderCanvas.repaintBorder() }
            function onBaseStrokeChanged(): void { borderCanvas.repaintBorder() }
            function onTitleChanged(): void { borderCanvas.repaintBorder() }
            function onStatusChanged(): void { borderCanvas.repaintBorder() }
            function onFooterChanged(): void { borderCanvas.repaintBorder() }
            function onFooterRightChanged(): void { borderCanvas.repaintBorder() }
        }

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            ctx.clearRect(0, 0, width, height)

            const kind = root.frameKind
            if (kind === "none") return

            const x0 = Math.floor(root.colW / 2) + 0.5
            const x1 = Math.floor(width - root.colW / 2) - 0.5
            const y0 = Math.floor(root.rowH / 2) + 0.5
            const y1 = Math.floor(height - root.rowH / 2) - 0.5
            if (x1 <= x0 + 4 || y1 <= y0 + 4) return

            const gapsTop = []
            const gapsBottom = []
            const gapAir = root.titleKind === "bracket" ? 2 : Math.round(root.colW * 0.6)
            if (headTag.visible) gapsTop.push([headTag.x - gapAir, headTag.x + headTag.width + gapAir])
            if (statusTag.visible) gapsTop.push([statusTag.x - gapAir, statusTag.x + statusTag.width + gapAir])
            if (footTag.visible) gapsBottom.push([footTag.x - gapAir, footTag.x + footTag.width + gapAir])
            if (footRightTag.visible) gapsBottom.push([footRightTag.x - gapAir, footRightTag.x + footRightTag.width + gapAir])

            const sortGaps = list => list.sort((a, b) => a[0] - b[0])
            sortGaps(gapsTop)
            sortGaps(gapsBottom)

            const strokeW = kind === "heavy" ? Math.max(2, root.baseStroke + 1)
                : kind === "block" ? Math.max(3, root.baseStroke + 2)
                : root.baseStroke

            ctx.strokeStyle = String(root.lineColor)
            ctx.fillStyle = String(root.lineColor)
            ctx.lineWidth = strokeW

            function drawSegmentedH(y, startX, endX, gaps) {
                let cursor = startX
                for (let i = 0; i < gaps.length; i++) {
                    const g0 = Math.max(startX, Math.min(endX, gaps[i][0]))
                    const g1 = Math.max(startX, Math.min(endX, gaps[i][1]))
                    if (g0 > cursor + 1) {
                        ctx.beginPath()
                        ctx.moveTo(cursor, y)
                        ctx.lineTo(g0, y)
                        ctx.stroke()
                    }
                    if (root.titleKind === "tab" && g1 > g0) {
                        const tick = Math.max(3, Math.round(root.rowH * 0.24))
                        ctx.beginPath()
                        ctx.moveTo(g0, y - tick)
                        ctx.lineTo(g0, y + tick)
                        ctx.moveTo(g1, y - tick)
                        ctx.lineTo(g1, y + tick)
                        ctx.stroke()
                    }
                    cursor = Math.max(cursor, g1)
                }
                if (endX > cursor + 1) {
                    ctx.beginPath()
                    ctx.moveTo(cursor, y)
                    ctx.lineTo(endX, y)
                    ctx.stroke()
                }
            }

            if (kind === "ascii") {
                ctx.setLineDash([Math.max(3, root.colW - 2), 2])
                drawSegmentedH(y0, x0 + 5, x1 - 5, gapsTop)
                drawSegmentedH(y1, x0 + 5, x1 - 5, gapsBottom)
                ctx.beginPath()
                ctx.moveTo(x0, y0 + 5)
                ctx.lineTo(x0, y1 - 5)
                ctx.moveTo(x1, y0 + 5)
                ctx.lineTo(x1, y1 - 5)
                ctx.stroke()
                ctx.setLineDash([])
                const pts = [[x0, y0], [x1, y0], [x0, y1], [x1, y1]]
                for (let i = 0; i < pts.length; i++) {
                    const px = pts[i][0], py = pts[i][1]
                    ctx.beginPath()
                    ctx.moveTo(px - 3, py)
                    ctx.lineTo(px + 3, py)
                    ctx.moveTo(px, py - 3)
                    ctx.lineTo(px, py + 3)
                    ctx.stroke()
                }
                return
            }

            if (kind === "dashed") {
                ctx.setLineDash([Math.max(4, root.colW), Math.max(3, Math.round(root.colW * 0.6))])
            }

            if (kind === "double") {
                const off = 2.5
                drawSegmentedH(y0 - 1, x0, x1, gapsTop)
                drawSegmentedH(y0 + off, x0 + off + 1, x1 - off - 1, gapsTop)
                drawSegmentedH(y1 + 1, x0, x1, gapsBottom)
                drawSegmentedH(y1 - off, x0 + off + 1, x1 - off - 1, gapsBottom)
                ctx.beginPath()
                ctx.moveTo(x0, y0 - 1); ctx.lineTo(x0, y1 + 1)
                ctx.moveTo(x0 + off + 1, y0 + off); ctx.lineTo(x0 + off + 1, y1 - off)
                ctx.moveTo(x1, y0 - 1); ctx.lineTo(x1, y1 + 1)
                ctx.moveTo(x1 - off - 1, y0 + off); ctx.lineTo(x1 - off - 1, y1 - off)
                ctx.stroke()
                return
            }

            const rad = kind === "round" ? Math.max(4, borderCanvas.r) : 0
            drawSegmentedH(y0, x0 + rad, x1 - rad, gapsTop)
            drawSegmentedH(y1, x0 + rad, x1 - rad, gapsBottom)

            ctx.beginPath()
            ctx.moveTo(x0, y0 + rad); ctx.lineTo(x0, y1 - rad)
            ctx.moveTo(x1, y0 + rad); ctx.lineTo(x1, y1 - rad)
            if (rad > 0) {
                ctx.moveTo(x0, y0 + rad); ctx.arcTo(x0, y0, x0 + rad, y0, rad)
                ctx.moveTo(x1 - rad, y0); ctx.arcTo(x1, y0, x1, y0 + rad, rad)
                ctx.moveTo(x0 + rad, y1); ctx.arcTo(x0, y1, x0, y1 - rad, rad)
                ctx.moveTo(x1, y1 - rad); ctx.arcTo(x1, y1, x1 - rad, y1, rad)
            }
            ctx.stroke()
        }
    }

    component FrameTag: Item {
        id: tag
        property string words: ""
        property color ink: root.titleColor
        property bool strong: false
        property real maxW: 0
        readonly property bool filled: root.titleKind === "inverse" && tag.strong
        readonly property string dressed: root.titleKind === "bracket"
            ? `[ ${tag.words} ]`
            : (tag.filled || root.titleKind === "inverse")
                ? ` ${tag.words} `
                : tag.words
        visible: tag.words.length > 0 && tag.maxW > root.colW * 3
        width: Math.min(tag.maxW, Math.ceil(face.implicitWidth + 4))
        height: root.rowH

        onXChanged: borderCanvas.repaintBorder()
        onWidthChanged: borderCanvas.repaintBorder()
        onVisibleChanged: borderCanvas.repaintBorder()

        Rectangle {
            anchors.fill: parent
            visible: tag.filled
            color: root.lineColor
        }

        Text {
            id: face
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            text: tag.dressed
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: tag.filled ? root.inverseInk : tag.ink
            font.family: ConnectStyle.fontMono
            font.pixelSize: ConnectStyle.typeCaption
            font.weight: tag.strong ? Font.Bold : Font.Normal
            renderType: Text.NativeRendering
        }
    }

    readonly property int tagEdge: root.titleKind === "plain" ? root.colW : root.colW * 2

    FrameTag {
        id: statusTag
        words: root.status
        ink: ConnectStyle.muted
        maxW: Math.max(0, root.width - root.tagEdge * 2 - (headTag.visible ? headTag.width + root.colW * 2 : 0))
        x: root.titleSide === "right" ? root.tagEdge : Math.round(root.width - root.tagEdge - width)
        y: 0
    }

    FrameTag {
        id: headTag
        words: root.rawTitle ? root.title : ConnectStyle.say(root.title)
        strong: true
        maxW: Math.max(0, root.width - root.tagEdge * 2)
        x: root.titleSide === "center"
            ? Math.round((root.width - width) / 2)
            : root.titleSide === "right"
                ? Math.round(root.width - root.tagEdge - width)
                : root.tagEdge
        y: 0
    }

    FrameTag {
        id: footTag
        words: ConnectStyle.say(root.footer)
        ink: ConnectStyle.muted
        maxW: Math.max(0, root.width - root.tagEdge * 2 - (footRightTag.visible ? footRightTag.width + root.colW * 2 : 0))
        x: root.tagEdge
        y: root.height - root.rowH
    }

    FrameTag {
        id: footRightTag
        words: ConnectStyle.say(root.footerRight)
        ink: ConnectStyle.muted
        maxW: Math.max(0, root.width - root.tagEdge * 2)
        x: Math.round(root.width - root.tagEdge - width)
        y: root.height - root.rowH
    }

    Item {
        id: body
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.leftMargin: root.sideInset
        anchors.rightMargin: root.sideInset
        anchors.topMargin: root.topInset
        anchors.bottomMargin: root.bottomInset
        implicitHeight: childrenRect.height
    }
}
