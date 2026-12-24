import QtQuick
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.album.kit

// A level (`meter`): a well in the page and a neutral light rising in it, its glyph at the foot. The hand and the
// wheel stay with the capsule that hosts it; under them the well opens a little and says its figure.
Item {
    id: root
    property Item host: null
    readonly property bool upright: root.host?.vertical ?? false
    readonly property bool muted: root.host?.muted ?? false
    readonly property bool alive: (root.host?.hovered ?? false) || (root.host?.held ?? false)
    readonly property real d: IrisStyle.density
    readonly property real corner: root.host?.corner ?? height / 2
    // Neutral whatever its host asks: a level at full is the largest plate of its panel, and colour there outshouts what is on.
    readonly property color fill: IrisTone.light ? IrisTone.thumb : Qt.tint(IrisTone.key, Qt.alpha(IrisTone.ink, root.muted ? 0.16 : 0.34)) // iris-literal: a level's step over its well
    readonly property real span: root.upright ? root.height : root.width
    readonly property real pocket: root.host?.pocket ?? Math.min(root.width, root.height)

    Rectangle {
        id: well
        anchors.fill: parent
        radius: root.corner
        color: root.alive ? IrisTone.hover : IrisTone.key
        Behavior on color { ColorAnimation { duration: IrisStyle.duration(140); easing.type: IrisStyle.feedbackEasing } }
        Print { ink: IrisTone.ink2 }
        Item {
            id: tide
            clip: true
            property real length: root.span * (root.host?.shownValue ?? 0)
            Behavior on length { enabled: !(root.host?.held ?? false); NumberAnimation { duration: IrisStyle.duration(160); easing.type: Easing.OutCubic } }
            y: root.upright ? well.height - length : 0
            width: root.upright ? well.width : length
            height: root.upright ? length : well.height
            Rectangle {
                y: -tide.y
                width: well.width
                height: well.height
                radius: root.corner
                gradient: Gradient {
                    orientation: root.upright ? Gradient.Vertical : Gradient.Horizontal
                    GradientStop { position: root.upright ? 0 : 1; color: ColorUtils.mix(root.fill, "white", 0.78) } // iris-literal: the light on the level's far end
                    GradientStop { position: root.upright ? 1 : 0; color: root.fill }
                }
                Print { ink: IrisStyle.onTintFor(root.fill) }
            }
        }
        MaterialSymbol {
            x: Math.round(root.upright ? (well.width - width) / 2 : (root.pocket - width) / 2)
            y: Math.round(root.upright ? well.height - root.pocket + (root.pocket - height) / 2 : (well.height - height) / 2)
            text: root.host?.icon ?? ""
            fill: 1
            iconSize: Math.round(18 * root.d)
            color: tide.length >= root.pocket * 0.72 ? IrisStyle.onTintFor(root.fill) : root.muted ? IrisTone.ink3 : IrisTone.ink
            Behavior on color { ColorAnimation { duration: IrisStyle.duration(140); easing.type: IrisStyle.feedbackEasing } }
        }
    }

    component Print: AlbumWords {
        property color ink
        readonly property real inset: Math.round(12 * root.d)
        visible: opacity > 0.01
        opacity: (root.host?.readout ?? false) && root.alive ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: IrisStyle.duration(140); easing.type: IrisStyle.feedbackEasing } }
        x: root.upright ? Math.round((well.width - width) / 2) : well.width - width - inset
        y: root.upright ? inset : Math.round((well.height - height) / 2)
        text: Math.round((root.host?.shownValue ?? 0) * 100)
        color: ink
        font.pixelSize: IrisStyle.typeMeta
        font.features: ({ "tnum": 1 })
    }
}
