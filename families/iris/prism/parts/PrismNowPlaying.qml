import QtQuick
import QtQuick.Effects
import qs
import qs.services
import qs.modules.common.functions
import qs.modules.shared.mediaControls.components
import qs.modules.iris.components
import qs.modules.iris.prism.core
import qs.modules.iris.prism.controls
import qs.modules.iris.prism.fx

Item {
    id: root
    property bool active: true
    property string form: "cover"
    readonly property bool bar: root.form === "bar"
    readonly property var player: MprisController.activePlayer
    readonly property bool playing: root.player !== null && media.effectiveTitle.length > 0
    readonly property real share: media.effectiveIsLive ? 1 : media.effectiveLength > 0 ? Math.min(1, media.effectivePosition / media.effectiveLength) : 0
    implicitHeight: !root.playing ? PrismTheme.dp(60) : root.bar ? PrismTheme.dp(68) : width

    PlayerBase { id: media; player: root.player; positionUpdatesActive: root.active && root.playing }

    Item {
        id: art
        anchors.fill: parent
        visible: root.playing && !root.bar
        layer.enabled: art.visible
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: shape
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }
        Item {
            id: artwork
            anchors.fill: parent
            IrisArtwork {
                id: cover
                anchors.fill: parent
                visible: art.visible
                source: art.visible ? media.displayedArtFilePath : ""
                radius: 0
                decodeSize: Math.max(width, height)
            }
            PrismEditorialImage {
                id: editorial
                anchors.fill: parent
                visible: art.visible
                textureSource: cover.texture
                active: root.active && art.visible
                overlayOnly: true
                // The lower sheet samples this same artwork through MultiEffect, so the
                // breakup continues beneath its blurred glass without touching controls.
                responding: artworkHover.hovered
                pointer: Qt.point(artworkHover.point.position.x / Math.max(1, width),
                                  artworkHover.point.position.y / Math.max(1, height))
            }
            HoverHandler {
                id: artworkHover
                enabled: root.active && art.visible
            }
        }
        // The sheet: the cover under it blurred, darkened, with the song on top.
        ShaderEffectSource {
            id: under
            x: sheet.x; y: sheet.y; width: sheet.width; height: sheet.height
            sourceItem: art.visible ? artwork : null
            sourceRect: Qt.rect(sheet.x, sheet.y, sheet.width, sheet.height)
            visible: false
            live: root.active
        }
        MultiEffect {
            x: sheet.x; y: sheet.y; width: sheet.width; height: sheet.height
            visible: art.visible
            source: under
            blurEnabled: true
            blur: 1
            blurMax: 48
            brightness: -0.18
            saturation: 0.1
            maskEnabled: true
            maskSource: sheetShape
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }
        Rectangle {
            id: sheet
            x: PrismTheme.dp(8)
            width: parent.width - PrismTheme.dp(16)
            // As tall as what it holds: no empty foot under the keys, and the cover keeps the rest.
            height: Math.min(parent.height - PrismTheme.dp(16), song.implicitHeight + PrismTheme.dp(36))
            y: parent.height - height - PrismTheme.dp(8)
            radius: PrismTheme.dp(20)
            color: Qt.rgba(0.07, 0.07, 0.09, 0.42) // iris-literal: Prism's own ink over its art, the same in every scheme
            // Glass catches light on its top edge only, brightest in the middle: a rim, never an outline.
            Rectangle {
                x: sheet.radius * 0.6
                y: 0
                width: sheet.width - x * 2
                height: 1
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "transparent" }
                    GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.26) } // iris-literal: Prism's own ink over its art, the same in every scheme
                    GradientStop { position: 1; color: "transparent" }
                }
            }
        }
    }
    // The bar: the cover blurred into its own ground, the cover small at the left, the song, its two keys, and the time
    // as a hairline along the foot.
    Item {
        id: strip
        anchors.fill: parent
        visible: root.playing && root.bar
        layer.enabled: strip.visible
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: shape
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }
        IrisArtwork {
            id: ground
            anchors.fill: parent
            source: strip.visible ? media.displayedArtFilePath : ""
            radius: 0
            decodeSize: PrismTheme.dp(96)
        }
        ShaderEffectSource {
            id: groundBlurSource
            anchors.fill: parent
            sourceItem: strip.visible ? ground : null
            hideSource: true
            visible: false
            live: root.active
        }
        MultiEffect {
            anchors.fill: parent
            source: groundBlurSource
            blurEnabled: true
            blur: 1
            blurMax: 48
            brightness: -0.3
            saturation: 0.15
        }
        // With no picture the ground is Prism's own smoke.
        Rectangle {
            anchors.fill: parent
            color: ground.bare ? PrismTheme.glassSheet : "transparent"
        }
        IrisArtwork {
            id: thumb
            x: PrismTheme.dp(10)
            anchors.verticalCenter: parent.verticalCenter
            width: PrismTheme.dp(48)
            height: width
            radius: PrismTheme.dp(12)
            source: strip.visible ? media.displayedArtFilePath : ""
            decodeSize: width * 2
        }
        Column {
            anchors.left: thumb.right
            anchors.leftMargin: PrismTheme.dp(12)
            anchors.right: barKeys.left
            anchors.rightMargin: PrismTheme.dp(8)
            anchors.verticalCenter: parent.verticalCenter
            spacing: PrismTheme.dp(1)
            PrismText {
                width: parent.width
                text: media.effectiveTitle
                color: PrismTheme.paper
                font.pixelSize: PrismTheme.body
                font.weight: Font.DemiBold
            }
            PrismText {
                width: parent.width
                text: media.effectiveArtist
                color: Qt.rgba(1, 1, 1, 0.64) // iris-literal: Prism's own ink over its art, the same in every scheme
                font.pixelSize: PrismTheme.small
            }
        }
        Row {
            id: barKeys
            anchors.right: parent.right
            anchors.rightMargin: PrismTheme.dp(10)
            anchors.verticalCenter: parent.verticalCenter
            spacing: PrismTheme.dp(4)
            PrismRound { overArt: true; solid: true; implicitWidth: PrismTheme.dp(38); glyph: media.effectiveIsPlaying ? "pause" : "play_arrow"; glyphSize: PrismTheme.dp(22); anchors.verticalCenter: parent.verticalCenter; onClicked: media.togglePlaying() }
            PrismRound { overArt: true; implicitWidth: PrismTheme.dp(32); glyph: "skip_next"; enabled_: media.effectiveCanGoNext; anchors.verticalCenter: parent.verticalCenter; onClicked: media.next() }
        }
        Rectangle {
            anchors.bottom: parent.bottom
            width: Math.round(parent.width * root.share * 2) / 2
            height: PrismTheme.dp(2)
            color: Qt.rgba(1, 1, 1, 0.8) // iris-literal: Prism's own ink over its art, the same in every scheme
        }
    }

    Rectangle { id: shape; anchors.fill: parent; radius: root.bar ? PrismTheme.dp(18) : PrismTheme.dp(24); visible: false; layer.enabled: true }

    Item {
        anchors.fill: parent
        visible: !root.playing
        Rectangle {
            anchors.fill: parent
            radius: PrismTheme.dp(18)
            color: PrismTheme.fill
        }
        Rectangle {
            id: rest
            x: PrismTheme.dp(10)
            anchors.verticalCenter: parent.verticalCenter
            width: PrismTheme.dp(40)
            height: width
            radius: PrismTheme.dp(12)
            color: PrismTheme.accentPlate
            PrismGlyph {
                anchors.centerIn: parent
                text: "music_note"
                iconSize: PrismTheme.dp(20)
                color: PrismTheme.accentInk
            }
        }
        PrismText {
            anchors.left: rest.right
            anchors.leftMargin: PrismTheme.dp(12)
            anchors.right: parent.right
            anchors.rightMargin: PrismTheme.dp(12)
            anchors.verticalCenter: parent.verticalCenter
            text: Translation.tr("Nothing playing")
            color: PrismTheme.ink2
            font.pixelSize: PrismTheme.body
            font.weight: Font.Medium
            elide: Text.ElideRight
        }
    }
    Rectangle { id: sheetShape; width: sheet.width; height: sheet.height; radius: sheet.radius; visible: false; layer.enabled: true }

    Column {
        id: song
        visible: art.visible
        x: sheet.x + PrismTheme.dp(16)
        y: sheet.y + PrismTheme.dp(18)
        width: sheet.width - PrismTheme.dp(32)
        spacing: PrismTheme.dp(3)
        PrismText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: media.effectiveTitle
            color: PrismTheme.paper
            font.pixelSize: PrismTheme.head
            font.weight: Font.DemiBold
            font.letterSpacing: -PrismTheme.head * 0.012
        }
        PrismText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: media.effectiveArtist
            color: Qt.rgba(1, 1, 1, 0.66) // iris-literal: Prism's own ink over its art, the same in every scheme
            font.pixelSize: PrismTheme.body
        }
        Item { width: 1; height: PrismTheme.dp(10) }
        // The scrubber, its times at each end.
        Item {
            width: parent.width
            height: PrismTheme.dp(18)
            PrismText { id: at; anchors.verticalCenter: parent.verticalCenter; text: StringUtils.friendlyTimeForSeconds(media.effectivePosition); figures: true; color: Qt.rgba(1, 1, 1, 0.6); font.pixelSize: PrismTheme.caption * 0.9 } // iris-literal: Prism's own ink over its art, the same in every scheme
            PrismText { id: total; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: media.lengthText; figures: true; color: Qt.rgba(1, 1, 1, 0.6); font.pixelSize: PrismTheme.caption * 0.9 } // iris-literal: Prism's own ink over its art, the same in every scheme
            Rectangle {
                id: bar
                anchors.left: at.right; anchors.leftMargin: PrismTheme.dp(8)
                anchors.right: total.left; anchors.rightMargin: PrismTheme.dp(8)
                anchors.verticalCenter: parent.verticalCenter
                height: seek.containsMouse || seek.pressed ? PrismTheme.dp(6) : PrismTheme.dp(4)
                radius: height / 2
                color: Qt.rgba(1, 1, 1, 0.22) // iris-literal: Prism's own ink over its art, the same in every scheme
                Behavior on height { NumberAnimation { duration: PrismTheme.ms(140); easing.type: Easing.OutCubic } }
                Rectangle { width: Math.round(parent.width * root.share * 2) / 2; height: parent.height; radius: parent.radius; color: PrismTheme.paper }
                MouseArea {
                    id: seek
                    anchors.fill: parent
                    anchors.margins: -PrismTheme.dp(6)
                    hoverEnabled: true
                    enabled: media.effectiveCanSeek
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => media.seek(media.effectiveLength * Math.max(0, Math.min(1, (mouse.x - PrismTheme.dp(6)) / bar.width)))
                }
            }
        }
        Item { width: 1; height: PrismTheme.dp(8) }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: PrismTheme.dp(20)
            PrismRound { overArt: true; implicitWidth: PrismTheme.dp(38); glyph: "skip_previous"; glyphSize: PrismTheme.dp(22); enabled_: media.effectiveCanGoPrevious; anchors.verticalCenter: parent.verticalCenter; onClicked: media.previous() }
            PrismRound { overArt: true; solid: true; implicitWidth: PrismTheme.dp(48); glyph: media.effectiveIsPlaying ? "pause" : "play_arrow"; glyphSize: PrismTheme.dp(28); onClicked: media.togglePlaying() }
            PrismRound { overArt: true; implicitWidth: PrismTheme.dp(38); glyph: "skip_next"; glyphSize: PrismTheme.dp(22); enabled_: media.effectiveCanGoNext; anchors.verticalCenter: parent.verticalCenter; onClicked: media.next() }
        }
    }
}
