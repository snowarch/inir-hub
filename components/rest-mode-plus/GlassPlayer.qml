pragma ComponentBehavior: Bound

// Under the bars: one sheet of glass with the cover, the song and its keys, how far it is, the volume and the brightness

import QtQuick
import QtQuick.Effects
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

Item {
    id: root

    property real d: 1
    property var song: null  // the SongCard, which knows the song and moves through it
    property var light: null // the screen's brightness
    property Item scene: null // what the glass lies on
    signal swapPressed()

    readonly property real edge: Math.round(20 * root.d)
    width: Math.round(780 * root.d)
    height: Math.round(188 * root.d)

    // ── The glass: the blur shows through, light falls on it from above and catches its edge ──
    RectangularShadow {
        anchors.fill: parent
        radius: glass.radius
        blur: 50 * root.d
        offset.y: 14 * root.d
        color: FamilyStyle.inkOnLight
        opacity: 0.35
    }
    Rectangle { // the edge
        anchors.fill: parent
        radius: glass.radius
        gradient: Gradient {
            GradientStop { position: 0; color: ColorUtils.applyAlpha(FamilyStyle.onMedia, 0.5) }
            GradientStop { position: 0.45; color: ColorUtils.applyAlpha(FamilyStyle.onMedia, 0.1) }
            GradientStop { position: 1; color: ColorUtils.applyAlpha(FamilyStyle.onMedia, 0.26) }
        }
    }
    Item { // what lies behind, softer and brighter
        id: behind
        anchors.fill: glass
        visible: false
        layer.enabled: true
        clip: true
        readonly property real over: Math.round(40 * root.d) // so the soft edge of the blur stays outside
        ShaderEffectSource {
            id: small
            width: Math.round((behind.width + 2 * behind.over) / 2)
            height: Math.round((behind.height + 2 * behind.over) / 2)
            textureSize: Qt.size(width, height)
            sourceItem: root.scene
            sourceRect: Qt.rect(root.x + glass.x - behind.over, root.y + glass.y - behind.over, 2 * width, 2 * height)
            visible: false
        }
        MultiEffect {
            x: -behind.over
            y: -behind.over
            width: small.width
            height: small.height
            transformOrigin: Item.TopLeft
            scale: 2
            source: small
            autoPaddingEnabled: false
            blurEnabled: true
            blur: 1
            blurMax: 24
            saturation: 0.35
        }
        Rectangle { anchors.fill: parent; color: FamilyStyle.inkOnLight; opacity: 0.2 } // white text on a bright picture
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: ColorUtils.applyAlpha(FamilyStyle.onMedia, 0.15) }
                GradientStop { position: 1; color: ColorUtils.applyAlpha(FamilyStyle.onMedia, 0.05) }
            }
        }
    }
    Rectangle { id: glass; anchors.fill: parent; anchors.margins: 1.5; radius: Math.round(44 * root.d); visible: false; layer.enabled: true }
    MultiEffect {
        anchors.fill: glass
        source: behind
        maskEnabled: true
        maskSource: glass
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
    }
    MouseArea { anchors.fill: parent; hoverEnabled: true } // clicks on the glass itself do not close

    Cover {
        id: cover
        d: root.d * 0.5
        x: root.edge
        y: root.edge
        width: root.height - 2 * root.edge
        corner: glass.radius - root.edge
    }
    Item {
        anchors.left: cover.right
        anchors.leftMargin: Math.round(24 * root.d)
        anchors.right: parent.right
        anchors.rightMargin: Math.round(28 * root.d)
        anchors.top: cover.top
        anchors.bottom: cover.bottom

        Column {
            anchors.left: parent.left
            anchors.right: keys.left
            anchors.rightMargin: Math.round(16 * root.d)
            anchors.verticalCenter: keys.verticalCenter
            spacing: Math.round(1 * root.d)
            component Line: Text {
                width: parent.width
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: FamilyStyle.onMedia
                font.family: FamilyStyle.fontMain
            }
            Line {
                text: root.song.title || Translation.tr("Nothing is playing")
                font.pixelSize: Math.round(23 * root.d)
                font.weight: FamilyStyle.weight(Font.DemiBold)
            }
            Line {
                text: root.song.artist
                opacity: 0.72
                font.pixelSize: Math.round(18 * root.d)
            }
        }
        SongKeys {
            id: keys
            d: root.d
            song: root.song
            size: 38
            anchors.right: words.left
            anchors.rightMargin: Math.round(14 * root.d)
            height: Math.round(58 * root.d)
            spacing: Math.round(8 * root.d)
        }
        SongKey {
            id: words
            d: root.d
            glyphSize: 26
            glyph: "lyrics"
            label: Translation.tr("Show the lyrics")
            anchors.right: parent.right
            anchors.verticalCenter: keys.verticalCenter
            onPressed: root.swapPressed()
        }

        component Clock: Text {
            anchors.verticalCenter: track.verticalCenter
            visible: track.visible
            color: FamilyStyle.onMedia
            opacity: 0.72
            font.family: FamilyStyle.fontMain
            font.pixelSize: Math.round(16 * root.d)
            font.weight: FamilyStyle.weight(Font.Medium)
            font.features: ({ "tnum": 1 })
        }
        Clock { text: root.song.clockText(root.song.shownAt) }
        SeekBar {
            id: track
            d: root.d
            song: root.song
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(84 * root.d) - height / 2
            width: parent.width - Math.round(116 * root.d)
            height: Math.round((track.lively ? 14 : 8) * root.d)
            Behavior on height { NumberAnimation { duration: FamilyStyle.feedbackDuration; easing.type: FamilyStyle.feedbackEasing } }
        }
        Clock { anchors.right: parent.right; text: "-" + root.song.clockText(root.song.length - root.song.shownAt) }

        Row {
            id: levels
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            spacing: Math.round(44 * root.d)
            readonly property real each: root.light ? (width - spacing) / 2 : width
            VolumeSlider { width: levels.each; d: root.d }
            LightSlider { width: levels.each; d: root.d; light: root.light }
        }
    }
}
