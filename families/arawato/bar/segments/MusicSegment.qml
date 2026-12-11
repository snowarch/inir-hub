pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style

RowLayout {
    id: root
    property string outputName: ""

    readonly property var player: MprisController.activePlayer
    readonly property bool isPlaying: player?.isPlaying ?? false
    readonly property string trackTitle: {
        const t = MprisController.titleOf(player)
        return t.length > 0 ? t : "idle"
    }

    spacing: 5

    Text {
        text: root.isPlaying ? "♪" : "⏸"
        color: root.isPlaying ? ArawatoStyle.crimson : ArawatoStyle.mute
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textUi
    }

    Item {
        id: marqueeViewport
        readonly property int gap: 24
        readonly property bool overflow: segText1.implicitWidth > width
        property real offset: 0

        Layout.preferredWidth: Math.min(125, Math.max(36, segText1.implicitWidth))
        Layout.maximumWidth: 125
        implicitHeight: segText1.implicitHeight
        clip: true

        Connections {
            target: root
            function onTrackTitleChanged() { marqueeViewport.offset = 0 }
        }

        Timer {
            interval: 34
            repeat: true
            running: root.visible && root.isPlaying && marqueeViewport.overflow && ArawatoStyle.animationsEnabled && !ArawatoStyle.lowPower
            onTriggered: {
                const span = segText1.implicitWidth + marqueeViewport.gap
                marqueeViewport.offset = (marqueeViewport.offset + 1.1) % span
            }
        }

        Text {
            id: segText1
            x: marqueeViewport.overflow ? -marqueeViewport.offset : 0
            text: root.trackTitle
            color: ArawatoStyle.bone
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textUi
        }

        Text {
            visible: marqueeViewport.overflow
            x: segText1.x + segText1.implicitWidth + marqueeViewport.gap
            text: root.trackTitle
            color: ArawatoStyle.bone
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textUi
        }
    }
}
