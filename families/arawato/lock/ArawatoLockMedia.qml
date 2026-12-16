pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.services
import qs.modules.arawato.style

// Compact TUI media, optional Cava bars, and optional synced lyrics (off by default) for ArawatoLockView.
Rectangle {
    id: root

    property bool lockVisible: false

    readonly property var player: MprisController.activePlayer
    readonly property bool hasPlayer: player !== null && (MprisController.titleOf(player) ?? "").length > 0
    readonly property bool isPlaying: player ? (player.isPlaying ?? false) : false
    readonly property string trackTitle: MprisController.titleOf(player) || Translation.tr("No playback")
    readonly property string trackArtist: MprisController.artistOf(player) || "---"

    readonly property bool visualizerEnabled: {
        void ArawatoConfig.revision
        return ArawatoConfig.options?.lock?.showVisualizer ?? true
    }
    readonly property bool lyricsEnabled: {
        void ArawatoConfig.revision
        return ArawatoConfig.options?.lock?.showLyrics ?? false
    }

    readonly property bool cavaRunning: root.lockVisible && root.visible && root.visualizerEnabled
        && root.hasPlayer && root.isPlaying && !ArawatoStyle.lowPower && !GameMode.active
    readonly property bool lyricsWanted: root.lockVisible && root.visible && root.lyricsEnabled
        && root.hasPlayer && root.isPlaying && !ArawatoStyle.lowPower

    property var cavaBars: [18, 36, 54, 30, 68, 84, 48, 26, 62, 76, 40, 22, 52, 70, 34, 20]
    property bool _lyricsSubscribed: false

    function _syncLyricsSubscription(): void {
        if (root.lyricsWanted && !root._lyricsSubscribed) {
            root._lyricsSubscribed = true
            LyricsService.subscribe(root)
        } else if (!root.lyricsWanted && root._lyricsSubscribed) {
            root._lyricsSubscribed = false
            LyricsService.unsubscribe(root)
        }
    }

    onLyricsWantedChanged: root._syncLyricsSubscription()
    Component.onCompleted: root._syncLyricsSubscription()
    Component.onDestruction: {
        if (root._lyricsSubscribed) {
            root._lyricsSubscribed = false
            LyricsService.unsubscribe(root)
        }
    }

    readonly property string activeLyric: {
        if (!root.lyricsWanted || LyricsService.status !== "ok") return ""
        return String(LyricsService.slots?.[LyricsService.before] ?? "").trim()
    }
    readonly property string nextLyric: {
        if (!root.lyricsWanted || LyricsService.status !== "ok") return ""
        return String(LyricsService.slots?.[LyricsService.before + 1] ?? "").trim()
    }

    visible: root.hasPlayer
    implicitHeight: root.hasPlayer ? (mediaCol.implicitHeight + 12) : 0
    color: ArawatoStyle.carbon
    border.width: 1
    border.color: ArawatoStyle.dim

    Process {
        id: lockCavaProc
        running: root.cavaRunning
        command: ["bash", "-c", "command -v cava >/dev/null 2>&1 && printf '[general]\\nframerate=20\\nbars=16\\n[output]\\nmethod=raw\\nraw_target=/dev/stdout\\ndata_format=ascii\\nascii_max_range=100\\n' | cava -p /dev/stdin"]
        stdout: SplitParser {
            onRead: line => {
                const parts = line.trim().split(";").filter(s => s.length > 0)
                if (parts.length >= 8)
                    root.cavaBars = parts.slice(0, 16).map(v => Math.max(8, Math.min(100, parseInt(v, 10) || 8)))
            }
        }
    }

    ColumnLayout {
        id: mediaCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 6
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                Layout.fillWidth: true
                text: "♪ " + root.trackTitle + " — " + root.trackArtist
                color: ArawatoStyle.bone
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
                elide: Text.ElideRight
            }

            Text {
                text: "[◀◀]"
                color: ArawatoStyle.bone
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player) root.player.previous() }
            }
            Text {
                text: root.isPlaying ? "[❚❚]" : "[▶]"
                color: ArawatoStyle.crimson
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player) root.player.togglePlaying() }
            }
            Text {
                text: "[▶▶]"
                color: ArawatoStyle.bone
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player) root.player.next() }
            }
        }

        // Synced lyrics (opt-in, off by default)
        ColumnLayout {
            visible: root.activeLyric.length > 0
            Layout.fillWidth: true
            spacing: 1
            Rectangle { Layout.fillWidth: true; height: 1; color: ArawatoStyle.dim }
            Text {
                Layout.fillWidth: true
                text: "» " + root.activeLyric
                color: ArawatoStyle.crimson
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
                font.bold: true
                elide: Text.ElideRight
            }
            Text {
                visible: root.nextLyric.length > 0
                Layout.fillWidth: true
                text: "  " + root.nextLyric
                color: ArawatoStyle.mute
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textMicro
                elide: Text.ElideRight
            }
        }

        // Cava spectrum bars (uses y offset instead of anchors.bottom inside Row)
        Item {
            visible: root.visualizerEnabled
            Layout.fillWidth: true
            implicitHeight: 14

            Row {
                anchors.fill: parent
                spacing: 2
                Repeater {
                    model: root.cavaBars
                    delegate: Item {
                        required property var modelData
                        readonly property real lvl: root.isPlaying ? (Number(modelData) / 100.0) : 0.14
                        width: Math.max(2, (parent.width - 30) / 16)
                        height: parent.height
                        Rectangle {
                            width: parent.width
                            height: Math.max(2, Math.round(parent.height * parent.lvl))
                            y: parent.height - height
                            color: root.isPlaying ? ArawatoStyle.crimson : ArawatoStyle.dim
                        }
                    }
                }
            }
        }
    }
}
