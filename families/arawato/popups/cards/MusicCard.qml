pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs
import qs.services
import qs.services.deferred
import qs.modules.common
import qs.modules.arawato.style
import qs.modules.arawato.state

ColumnLayout {
    id: root
    spacing: 8
    readonly property var player: MprisController.activePlayer
    readonly property bool isPlaying: player ? (player.isPlaying ?? false) : false
    readonly property string title: MprisController.titleOf(player) || Translation.tr("No playback")
    readonly property string artist: MprisController.artistOf(player) || "---"
    readonly property string art: MprisController.artUrlOf(player)
    readonly property real pos: MprisController.positionOf(player)
    readonly property real len: MprisController.lengthOf(player)
    readonly property real ratio: len > 0 ? Math.max(0, Math.min(1, pos / len)) : 0
    property bool miniCava: ArawatoStyle.cfg?.music?.cava ?? true
    property var cavaBars: [16, 32, 48, 28, 64, 80, 44, 24, 58, 72, 36, 20, 50, 68, 30, 18]

    readonly property bool cavaRunning: root.visible && root.miniCava && root.isPlaying && !ArawatoStyle.lowPower && !GameMode.active

    Process {
        id: miniCavaProc
        running: root.cavaRunning
        command: ["bash", "-c", "command -v cava >/dev/null 2>&1 && printf '[general]\nframerate=20\nbars=16\n[output]\nmethod=raw\nraw_target=/dev/stdout\ndata_format=ascii\nascii_max_range=100\n' | cava -p /dev/stdin"]
        stdout: SplitParser {
            onRead: line => {
                const parts = line.trim().split(";").filter(s => s.length > 0)
                if (parts.length >= 8)
                    root.cavaBars = parts.slice(0, 16).map(v => Math.max(8, Math.min(100, parseInt(v, 10) || 8)))
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10

        Rectangle {
            width: 58
            height: 58
            color: ArawatoStyle.carbon
            border.width: 1
            border.color: ArawatoStyle.crimson
            clip: true

            Image {
                anchors.fill: parent
                source: root.art
                sourceSize.width: 116
                sourceSize.height: 116
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: root.art.length > 0 && status === Image.Ready
            }
            Text {
                anchors.centerIn: parent
                visible: root.art.length === 0
                text: "♪"
                color: ArawatoStyle.crimson
                font.family: ArawatoStyle.fontDisplay
                font.pixelSize: ArawatoStyle.textUi * 2
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 2

            Item {
                id: titleMarquee
                readonly property int gap: 36
                readonly property bool overflow: titleText1.implicitWidth > width && width > 0
                property real offset: 0
                property int holdTicks: 28

                Layout.fillWidth: true
                Layout.minimumWidth: 0
                implicitHeight: titleText1.implicitHeight
                clip: true

                function resetScroll(): void { offset = 0; holdTicks = 28 }
                onOverflowChanged: if (!overflow) resetScroll()

                Connections {
                    target: root
                    function onTitleChanged(): void { titleMarquee.resetScroll() }
                }

                Timer {
                    interval: 32
                    repeat: true
                    running: root.visible && root.isPlaying && titleMarquee.overflow && ArawatoStyle.animationsEnabled && !ArawatoStyle.lowPower
                    onTriggered: {
                        if (titleMarquee.holdTicks > 0) { titleMarquee.holdTicks--; return }
                        const span = titleText1.implicitWidth + titleMarquee.gap
                        const next = titleMarquee.offset + 1.2
                        if (next >= span) { titleMarquee.offset = 0; titleMarquee.holdTicks = 28 }
                        else { titleMarquee.offset = next }
                    }
                }

                Text {
                    id: titleText1
                    x: titleMarquee.overflow ? -titleMarquee.offset : 0
                    text: root.title
                    color: ArawatoStyle.bone
                    font.family: ArawatoStyle.fontUi
                    font.pixelSize: ArawatoStyle.textUi
                    font.bold: true
                }

                Text {
                    visible: titleMarquee.overflow
                    x: titleText1.x + titleText1.implicitWidth + titleMarquee.gap
                    text: root.title
                    color: ArawatoStyle.bone
                    font.family: ArawatoStyle.fontUi
                    font.pixelSize: ArawatoStyle.textUi
                    font.bold: true
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: root.artist
                color: ArawatoStyle.mute
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
                elide: Text.ElideRight
            }
        }
    }

    Text {
        readonly property int cells: Math.round(root.ratio * 22)
        text: "█".repeat(cells) + "░".repeat(22 - cells)
        color: ArawatoStyle.crimson
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textSmall
    }

    Rectangle {
        visible: root.miniCava
        Layout.fillWidth: true
        implicitHeight: 24
        color: ArawatoStyle.carbon
        border.width: 1
        border.color: root.isPlaying ? ArawatoStyle.crimson : ArawatoStyle.dim

        Row {
            anchors.fill: parent
            anchors.margins: 3
            spacing: 2
            Repeater {
                model: root.cavaBars
                delegate: Rectangle {
                    required property var modelData
                    readonly property real level: root.isPlaying ? (Number(modelData) / 100.0) : 0.14
                    width: Math.max(2, (parent.width - 30) / 16)
                    height: Math.max(2, Math.round(parent.height * level))
                    anchors.bottom: parent.bottom
                    color: root.isPlaying ? ArawatoStyle.crimson : ArawatoStyle.dim
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 14

        Item { Layout.fillWidth: true }

        Text {
            text: "[◀◀]"
            color: ArawatoStyle.bone
            font.family: ArawatoStyle.fontUi
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player) root.player.previous() }
        }
        Text {
            text: root.isPlaying ? "[❚❚]" : "[▶]"
            color: ArawatoStyle.crimson
            font.family: ArawatoStyle.fontUi
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player) root.player.togglePlaying() }
        }
        Text {
            text: "[▶▶]"
            color: ArawatoStyle.bone
            font.family: ArawatoStyle.fontUi
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player) root.player.next() }
        }

        Item { Layout.fillWidth: true }

        Text {
            text: SongRec.running ? "[ID...]" : "[ID]"
            color: SongRec.running ? ArawatoStyle.crimson : ArawatoStyle.mute
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textSmall
            font.bold: SongRec.running
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: SongRec.toggleRunning(!SongRec.running) }
        }

        Text {
            visible: EasyEffects.available
            text: EasyEffects.active ? "[EQ:ON]" : "[EQ]"
            color: EasyEffects.active ? ArawatoStyle.crimson : ArawatoStyle.mute
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textSmall
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                onClicked: {
                    EasyEffects.toggle()
                    EasyEffects.refreshEqualizer()
                }
            }
        }

        Text {
            text: root.miniCava ? "[CAV:ON]" : "[CAV]"
            color: root.miniCava ? ArawatoStyle.crimson : ArawatoStyle.mute
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textSmall
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.miniCava = !root.miniCava }
        }
    }

    Flow {
        visible: EasyEffects.available && EasyEffects.active
        Layout.fillWidth: true
        spacing: 4
        Repeater {
            model: Object.keys(EasyEffects.equalizerPresets ?? {}).slice(0, 6)
            delegate: MainMenuBtn {
                required property string modelData
                label: modelData.toUpperCase()
                active: EasyEffects.equalizerPreset === modelData
                onClicked: EasyEffects.applyEqualizerPreset(modelData)
            }
        }
        MainMenuBtn { label: "[APP]"; onClicked: EasyEffects.openWindow() }
    }
}
