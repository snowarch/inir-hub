import QtQuick
import qs.services
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.album.kit

// One control of the Control Center (`controlTile`), of its library and of its widget. Off it is paper: a card, or a key where
// it lies on one. On, only its round key takes the picture's colour: the card stays paper, so four lit controls never outweigh the panel.
Item {
    id: root
    property Item host: null
    readonly property var data_: root.host?.skinData ?? ({})
    readonly property var control: root.data_.control ?? ({})
    readonly property bool wide: root.data_.shape === "wide"
    readonly property bool disc: root.data_.shape === "disc"
    readonly property bool lit: root.control.lit ?? false
    readonly property bool ready: root.control.ready ?? true
    readonly property bool hovered: root.ready && (root.host?.buttonHovered ?? root.host?.hovered ?? false)
    readonly property bool down: root.ready && (root.host?.down ?? false)
    readonly property color tint: root.control.tint ?? IrisTone.voice
    readonly property real d: IrisStyle.density
    readonly property real corner: root.host?.buttonRadius ?? root.host?.radius ?? IrisStyle.iconRadius(root.width)
    readonly property bool named: !root.wide && !root.disc && !(root.data_.bare ?? false) && (root.data_.named ?? false)

    component Drop: Rectangle {
        property color rest: IrisTone.key
        readonly property color over: root.lit ? root.tint : root.hovered ? IrisTone.hover : rest
        readonly property color high: root.lit ? ColorUtils.mix(root.tint, "white", root.hovered ? 0.72 : 0.82) : over // iris-literal: the light on a lit key
        gradient: Gradient {
            GradientStop { position: 0; color: high }
            GradientStop { position: 1; color: over }
        }
    }
    component Glyph: MaterialSymbol {
        property bool lit: root.lit
        text: root.control.glyph ?? ""
        fill: lit ? 1 : 0
        color: !root.ready ? IrisTone.ink3 : lit ? IrisStyle.onTintFor(root.tint) : IrisTone.ink
        scale: root.down ? 0.88 : 1
        Behavior on scale { NumberAnimation { duration: IrisStyle.duration(160); easing.type: Easing.OutBack } }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -Math.round(3 * root.d)
        visible: root.host?.visualFocus ?? false
        radius: root.corner + Math.round(3 * root.d)
        color: "transparent"
        border.width: 2
        border.color: IrisTone.spark
    }

    // A disc: the whole of it is the drop.
    Drop {
        anchors.fill: parent
        visible: root.disc
        rest: root.data_.loose ? IrisTone.card : IrisTone.key
        radius: Math.min(root.corner, Math.min(width, height) / 2)
        Glyph { anchors.centerIn: parent; iconSize: Math.round(parent.height * 0.48) }
    }
    // A small tile: a card, its key and its name under it.
    Rectangle {
        id: tile
        anchors.fill: parent
        visible: !root.wide && !root.disc
        radius: Math.min(root.corner, height / 2)
        color: root.hovered ? ColorUtils.mix(IrisTone.card, IrisTone.key, 0.4) : IrisTone.card
        Behavior on color { ColorAnimation { duration: IrisStyle.duration(140); easing.type: IrisStyle.feedbackEasing } }
        Column {
            anchors.centerIn: parent
            spacing: Math.round(4 * root.d)
            Drop {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.round(Math.min(root.named ? 30 * root.d : 36 * root.d, tile.height - 12 * root.d))
                height: width
                radius: width / 2
                Glyph { anchors.centerIn: parent; iconSize: Math.round(parent.height * 0.56) }
            }
            AlbumWords {
                visible: root.named
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(implicitWidth, tile.width - Math.round(8 * root.d))
                voice: "small"
                text: root.control.label ?? ""
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: IrisStyle.typeCaption
                color: !root.ready ? IrisTone.ink3 : root.lit ? IrisTone.ink : IrisTone.ink2
            }
        }
    }

    // A wide one: a card with its key and its words.
    Rectangle {
        anchors.fill: parent
        visible: root.wide
        radius: Math.min(root.corner, height / 2)
        color: root.hovered ? ColorUtils.mix(IrisTone.card, IrisTone.key, 0.4) : IrisTone.card
        Behavior on color { ColorAnimation { duration: IrisStyle.duration(140); easing.type: IrisStyle.feedbackEasing } }
        Drop {
            id: key
            readonly property real inset: Math.round((parent.height - height) / 2)
            x: inset
            y: inset
            width: root.data_.key || Math.round(34 * root.d)
            height: width
            radius: width / 2
            Glyph { anchors.centerIn: parent; iconSize: Math.round(key.height * 0.52) }
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            x: key.x + key.width + Math.round(10 * root.d)
            width: parent.width - x - (chevron.visible ? Math.round(28 * root.d) : Math.round(12 * root.d))
            AlbumWords {
                width: parent.width
                text: root.control.label ?? ""
                font.pixelSize: IrisStyle.typeLabel
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: IrisStyle.typeFootnote
                color: root.ready ? IrisTone.ink : IrisTone.ink3
            }
            AlbumWords {
                width: parent.width
                visible: text.length > 0
                voice: "small"
                level: 2
                text: root.ready ? root.control.detail ?? "" : Translation.tr("Unavailable")
            }
        }
        MaterialSymbol {
            id: chevron
            visible: root.data_.chevron ?? false
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: Math.round(10 * root.d)
            text: "chevron_right"
            rotation: root.data_.open ? 90 : 0
            iconSize: Math.round(16 * root.d)
            color: root.data_.open ? IrisTone.spark : IrisTone.ink3
            Behavior on rotation { NumberAnimation { duration: IrisStyle.duration(200); easing.type: Easing.OutCubic } }
        }
    }
}
