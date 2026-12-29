pragma ComponentBehavior: Bound

// Media deck router: lazy-loads VinylDisc (default), CdDisc, or CassetteDeck
// and provides the shared bass halo + 60-bar radial spectrum for disc modes.

import QtQuick
import QtQuick.Effects
import qs.modules.common
import "Spectrum.js" as Spectrum

Item {
    id: root

    property string artUrl: ""
    property bool spinning: false
    property real progress: 0
    property var points: []
    property real ceiling: 100
    property real bass: 0

    readonly property string mediaStyle: Skin.mediaStyle
    readonly property bool isCassette: root.mediaStyle === "cassette"
    readonly property bool isMiniDisc: root.mediaStyle === "minidisc"
    readonly property bool isReel: root.mediaStyle === "reel"
    readonly property bool isFlatDeck: root.isCassette || root.isMiniDisc || root.isReel
    readonly property bool isCd: root.mediaStyle === "cd"

    readonly property int bars: 60 // literal: radial spectrum spokes around the disc
    readonly property var levels: Spectrum.levels(root.points, root.bars / 2, root.ceiling)
    readonly property real ring: 16 // literal: max spectrum bar reach outside the disc
    readonly property real disc: Math.min(width, height) - root.ring * 2

    // Cassette deck loaded on demand
    Loader {
        anchors.fill: parent
        active: root.isCassette
        opacity: status === Loader.Ready ? 1 : 0
        Behavior on opacity { enabled: Appearance.animationsEnabled; NumberAnimation { duration: 180 } }
        sourceComponent: CassetteDeck {
            artUrl: root.artUrl
            spinning: root.spinning
            progress: root.progress
            points: root.points
            ceiling: root.ceiling
            bass: root.bass
        }
    }

    // MiniDisc cartridge loaded on demand
    Loader {
        anchors.fill: parent
        active: root.isMiniDisc
        opacity: status === Loader.Ready ? 1 : 0
        Behavior on opacity { enabled: Appearance.animationsEnabled; NumberAnimation { duration: 180 } }
        sourceComponent: MiniDiscDeck {
            artUrl: root.artUrl
            spinning: root.spinning
            progress: root.progress
            points: root.points
            ceiling: root.ceiling
            bass: root.bass
        }
    }

    // Studio Reel-to-Reel open tape deck loaded on demand
    Loader {
        anchors.fill: parent
        active: root.isReel
        opacity: status === Loader.Ready ? 1 : 0
        Behavior on opacity { enabled: Appearance.animationsEnabled; NumberAnimation { duration: 180 } }
        sourceComponent: ReelDeck {
            artUrl: root.artUrl
            spinning: root.spinning
            progress: root.progress
            points: root.points
            ceiling: root.ceiling
            bass: root.bass
        }
    }

    // Disc modes: shared radial spectrum + bass halo + lazy-loaded VinylDisc or CdDisc
    Item {
        anchors.fill: parent
        visible: !root.isFlatDeck

        // Soft bass-reactive halo behind the disc (crisp accent border ring in ANSi)
        Rectangle {
            anchors.centerIn: parent
            width: root.disc + (Skin.ansi ? 4 : 0)
            height: root.disc + (Skin.ansi ? 4 : 0)
            radius: width / 2
            color: Skin.ansi ? "transparent" : Skin.accent
            border.width: Skin.ansi ? 1 : 0
            border.color: Skin.accent
            layer.enabled: root.visible && !root.isFlatDeck && !Skin.ansi
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: Skin.accent
                shadowBlur: 1
                blurMax: 48 // literal: wide soft bass halo
                shadowScale: 1.04 + 0.16 * root.bass
                shadowOpacity: 0.25 + 0.75 * root.bass
            }
        }

        // Mirrored radial spectrum bars around the disc
        Repeater {
            model: root.isFlatDeck ? 0 : root.bars
            Item {
                id: spoke
                required property int index
                readonly property int half: root.bars / 2
                readonly property real level: root.levels[spoke.index < spoke.half ? spoke.index : root.bars - 1 - spoke.index] || 0
                anchors.fill: parent
                rotation: spoke.index * 360 / root.bars
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Skin.ansi ? 2 : 3
                    height: 3 + (root.ring - 3) * spoke.level
                    y: root.height / 2 - root.disc / 2 - height - 1
                    radius: Skin.ansi ? 0 : width / 2
                    color: Skin.accent
                    opacity: 0.35 + 0.65 * spoke.level
                    Behavior on height { NumberAnimation { duration: 90 } } // literal: smooths cava's frames
                }
            }
        }

        Loader {
            anchors.fill: parent
            active: !root.isFlatDeck && !root.isCd
            opacity: status === Loader.Ready ? 1 : 0
            Behavior on opacity { enabled: Appearance.animationsEnabled; NumberAnimation { duration: 180 } }
            sourceComponent: VinylDisc {
                artUrl: root.artUrl
                spinning: root.spinning
                progress: root.progress
                bass: root.bass
                discSize: root.disc
            }
        }

        Loader {
            anchors.fill: parent
            active: root.isCd
            opacity: status === Loader.Ready ? 1 : 0
            Behavior on opacity { enabled: Appearance.animationsEnabled; NumberAnimation { duration: 180 } }
            sourceComponent: CdDisc {
                artUrl: root.artUrl
                spinning: root.spinning
                bass: root.bass
                discSize: root.disc
            }
        }
    }
}
