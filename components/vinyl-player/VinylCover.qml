pragma ComponentBehavior: Bound

// The record: the cover over the whole disc with faint grooves and a vinyl centre, spinning while the track plays,
// and a ring of spectrum bars around it that moves with the music.

import QtQuick
import QtQuick.Effects
import qs.modules.common
import qs.modules.ii.kit
import qs.modules.common.widgets
import "Spectrum.js" as Spectrum

Item {
    id: root

    property string artUrl: ""
    property bool spinning: false
    property var points: []
    property real ceiling: 100
    property real bass: 0

    readonly property int bars: 60 // literal: bars around the record
    readonly property var levels: Spectrum.levels(root.points, root.bars / 2, root.ceiling)
    readonly property real ring: 16 // literal: the longest a spectrum bar reaches past the disc
    readonly property real disc: Math.min(width, height) - root.ring * 2

    // A soft halo of the theme colour behind the record that swells with the bass.
    Rectangle {
        anchors.centerIn: parent
        width: root.disc
        height: root.disc
        radius: width / 2
        color: SidebarStyle.accent
        layer.enabled: root.visible
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: SidebarStyle.accent
            shadowBlur: 1
            blurMax: 48 // literal: a wide, soft halo
            shadowScale: 1.04 + 0.16 * root.bass
            shadowOpacity: 0.25 + 0.75 * root.bass
        }
    }

    // The spectrum, mirrored left and right so the bass sits at the top and bottom of the record.
    Repeater {
        model: root.bars
        Item {
            id: spoke
            required property int index
            readonly property int half: root.bars / 2
            readonly property real level: root.levels[spoke.index < spoke.half ? spoke.index : root.bars - 1 - spoke.index] || 0
            anchors.fill: parent
            rotation: spoke.index * 360 / root.bars
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 3
                height: 3 + (root.ring - 3) * spoke.level
                y: root.height / 2 - root.disc / 2 - height - 1
                radius: width / 2
                color: SidebarStyle.accent
                opacity: 0.35 + 0.65 * spoke.level
                Behavior on height { NumberAnimation { duration: 90 } } // literal: smooths cava's frames
            }
        }
    }

    Item {
        id: record
        anchors.centerIn: parent
        width: root.disc
        height: root.disc

        RotationAnimator on rotation {
            from: record.rotation
            to: record.rotation + 360
            duration: 9000 // literal: one turn of the record, slow like a turntable at a glance
            loops: Animation.Infinite
            running: root.spinning && root.visible
        }

        // The cover pressed over the whole disc.
        Image {
            id: cover
            anchors.fill: parent
            source: root.artUrl
            visible: false
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            sourceSize: Qt.size(width * 2, height * 2)
        }
        Rectangle {
            id: discMask
            anchors.fill: parent
            radius: width / 2
            visible: false
            layer.enabled: true
        }
        MultiEffect {
            anchors.fill: parent
            visible: cover.status === Image.Ready
            source: cover
            maskEnabled: true
            maskSource: discMask
        }
        Rectangle {
            anchors.fill: parent
            visible: cover.status !== Image.Ready
            radius: width / 2
            color: Appearance.colors.colLayer4
            MaterialSymbol {
                anchors.centerIn: parent
                text: "music_note"
                iconSize: parent.width * 0.26
                color: SidebarStyle.subtext
            }
        }

        // Faint grooves over the cover, so it still reads as a record.
        Repeater {
            model: 7
            Rectangle {
                required property int index
                anchors.centerIn: parent
                width: record.width * (0.92 - index * 0.08)
                height: width
                radius: width / 2
                color: "transparent"
                border.width: 1
                border.color: index % 2 === 0 ? SidebarStyle.text : Appearance.colors.colLayer0
                opacity: 0.08 + 0.04 * root.bass // literal: grooves are a texture, not a line to read
            }
        }

        // The vinyl centre: a dark label with an accent rim, and the spindle hole.
        Rectangle {
            anchors.centerIn: parent
            width: record.width * 0.28
            height: width
            radius: width / 2
            color: Appearance.colors.colLayer0
            border.width: 1.5
            border.color: Qt.alpha(SidebarStyle.accent, 0.5 + 0.5 * root.bass)
            scale: 1 + 0.04 * root.bass
            Rectangle {
                anchors.centerIn: parent
                width: parent.width * 0.6
                height: width
                radius: width / 2
                color: "transparent"
                border.width: 1
                border.color: Qt.alpha(SidebarStyle.text, 0.12)
            }
            Rectangle {
                anchors.centerIn: parent
                width: parent.width * 0.18
                height: width
                radius: width / 2
                color: SidebarStyle.text
                opacity: 0.6 // literal: the spindle, a soft dot rather than a hard one
            }
        }
    }
}
