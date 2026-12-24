pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.modules.common.functions
import qs.modules.iris.style
import qs
import qs.services
import qs.modules.iris.components
import qs.modules.iris.frame

// Where the desktop rests while it is arranged: an album's page in the colour of its own wallpaper (IrisTone). The
// wallpaper goes on past the desktop, out of focus, and melts down into the page (AlbumBackdrop); `inside` melts the
// desktop's own the same way under its widgets, so there is no card to see, only a picture that becomes a page. An option
// page lifts the desktop off it (IrisTone.lifts): whole, with its frame, its edge (`over`) and its shadow. `inside` also
// draws the accent rims on the bodies a carried widget snaps to.
Item {
    id: root

    property string side: "under"
    property string output: ""
    property var room: null
    property var card: ({ x: 0, y: 0, s: 1, p: 0 })
    property bool waiting: false
    property string still: ""
    // The wallpaper as the desktop draws it (Background).
    property Item picture: null
    // The desktop's picture is this stage's to dim: no scrim of the desktop's own over it.
    readonly property bool carriesPicture: true
    // Never block the entrance zoom on slow decodes; the blurred stage fades in smoothly once decoded.
    readonly property bool ready: true

    readonly property real d: IrisStyle.density
    readonly property real p: Math.max(0, Math.min(1, root.card.p))
    readonly property real cardX: root.card.x
    readonly property real cardY: root.card.y
    readonly property real cardW: root.width * root.card.s
    readonly property real cardH: root.height * root.card.s
    // A tighter corner than a panel's: what rests in the desktop's own corners stays whole inside it.
    // The frame lies on the card's edge: its outer corner is concentric with the one the frame draws inside.
    readonly property real cornerSize: Math.round((IrisFrame.framed ? IrisFrame.cardCorner * root.card.s : IrisStyle.radiusTile) * root.p)
    readonly property color ground: IrisTone.ground
    readonly property real lift: IrisTone.liftOf(root.output)
    readonly property real melted: root.p * (1 - root.lift)

    // The ground is there from the first frame; the picture over it arrives when it is decoded.
    Rectangle {
        anchors.fill: parent
        visible: root.side === "under" && root.p > 0.001
        color: ColorUtils.applyAlpha(root.ground, root.p)
    }

    Loader {
        id: under
        anchors.fill: parent
        active: root.side === "under" && root.p > 0.001
        asynchronous: true
        sourceComponent: Item {
            anchors.fill: parent
            opacity: Math.min(1, root.p * 1.6)

            AlbumBackdrop {
                anchors.fill: parent
                picture: root.picture
                still: root.still
                card: Qt.rect(root.cardX, root.cardY, root.cardW, root.cardH)
                corner: root.cornerSize
                lift: root.lift
            }
            IrisBodyShadow {
                visible: root.lift > 0.01
                opacity: root.lift
                x: root.cardX
                y: root.cardY + 16 * root.d * root.p
                width: root.cardW
                height: root.cardH
                radius: root.cornerSize
                blur: 60 * root.d
                spread: -8 * root.d
                color: ColorUtils.applyAlpha(IrisTone.shadow, Math.min(0.9, IrisTone.shadow.a * 1.8) * root.p) // iris-literal: the cover's own lift
            }
        }
    }

    // The card's shape at the desktop's own size (cut by CardPicture.frag).
    readonly property Item cardMask: root.side === "over" ? mask : null
    readonly property real cardCorner: root.cornerSize / Math.max(0.2, root.card.s)
    Item {
        id: mask
        width: root.width
        height: root.height
        visible: false
        Rectangle {
            anchors.fill: parent
            radius: root.cardCorner
            color: "#ffffff" // iris-literal: an opacity mask, only its alpha counts
        }
    }

    Rectangle {
        visible: root.side === "over" && root.p > 0.005
        x: root.cardX
        y: root.cardY
        width: root.cardW
        height: root.cardH
        radius: root.cornerSize
        color: "transparent"
        border.width: 1
        border.color: IrisTone.line
        opacity: root.p * root.lift
    }

    Loader {
        anchors.fill: parent
        active: root.side === "inside" && root.melted > 0.001
        sourceComponent: AlbumBackdrop {
            anchors.fill: parent
            inside: true
            picture: root.picture
            still: root.still
            amount: root.melted
            scaleNow: root.card.s
        }
    }

    // inside (shrunk with the desktop, desktop px): accent rims on the bar, island or dock a carried widget lines up with.
    readonly property var lit: {
        const out = ({})
        if (root.side !== "inside" || DesktopArrange.dragOutput !== root.output || DesktopArrange.phase === "idle") return out
        for (const line of DesktopArrange.slots)
            for (const id of (line?.ids ?? [])) out[id] = true
        for (const id in DesktopArrange.matched) out[id] = true
        return out
    }
    function outline(x: real, y: real, w: real, h: real, r: real): string {
        const half = Math.min(w, h) / 2
        if (r >= half - 0.5) {
            const c = Math.max(0, half)
            return `M ${x + c} ${y} L ${x + w - c} ${y} A ${c} ${c} 0 0 1 ${x + w} ${y + c}`
                + ` L ${x + w} ${y + h - c} A ${c} ${c} 0 0 1 ${x + w - c} ${y + h}`
                + ` L ${x + c} ${y + h} A ${c} ${c} 0 0 1 ${x} ${y + h - c}`
                + ` L ${x} ${y + c} A ${c} ${c} 0 0 1 ${x + c} ${y} Z`
        }
        const q = Math.min(r * 1.8409, half)
        const s = q * 0.55228475
        return `M ${x + q} ${y} L ${x + w - q} ${y}`
            + ` C ${x + w - q + s} ${y} ${x + w} ${y + q - s} ${x + w} ${y + q}`
            + ` L ${x + w} ${y + h - q}`
            + ` C ${x + w} ${y + h - q + s} ${x + w - q + s} ${y + h} ${x + w - q} ${y + h}`
            + ` L ${x + q} ${y + h}`
            + ` C ${x + q - s} ${y + h} ${x} ${y + h - q + s} ${x} ${y + h - q}`
            + ` L ${x} ${y + q}`
            + ` C ${x} ${y + q - s} ${x + q - s} ${y} ${x + q} ${y} Z`
    }
    readonly property real hair: 1 / Math.max(0.2, root.card.s)
    Repeater {
        model: root.side === "inside" ? DesktopArrange.bodiesOf(root.output) : []
        delegate: Item {
            id: rim
            required property var modelData
            readonly property bool on: Boolean(root.lit[rim.modelData.id])
            // Around the body, not on it: the live bar, island or dock draws over its own place.
            readonly property real out: 4 * root.hair
            x: rim.modelData.x - rim.out
            y: rim.modelData.y - rim.out
            width: rim.modelData.w + 2 * rim.out
            height: rim.modelData.h + 2 * rim.out
            visible: rim.width > 0 && rim.height > 0 && (rim.on || rimShape.opacity > 0.005)
            Shape {
                id: rimShape
                anchors.fill: parent
                opacity: rim.on ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 110; easing.type: IrisStyle.feedbackEasing } }
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: IrisStyle.tintFill(IrisStyle.accent)
                    strokeColor: IrisStyle.accent
                    strokeWidth: 2 * root.hair
                    PathSvg { path: root.outline(0, 0, rim.width, rim.height, (rim.modelData.radius ?? 0) + rim.out) }
                }
            }
        }
    }
}
