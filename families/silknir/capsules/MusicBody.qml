pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.services
import qs.modules.common.functions
import qs.modules.silknir.core

// Lazy-loaded Music capsule body with optional cover art (96x96 async, fallback to MusicDisc),
// multi-player switcher, shuffle/loop toggles and 1 s progress timer strictly while playing & visible.
ColumnLayout {
    id: root

    property var targetScreen: null

    readonly property var player: MprisController.activePlayer
    readonly property bool hasPlayer: Boolean(root.player)
    readonly property bool playing: root.hasPlayer && MprisController.isPlaying
    readonly property bool liveStream: root.hasPlayer && MprisController.isLive(root.player)
    readonly property bool activeTicking: root.visible && SilkState.worn && SilkState.openCapsule === "music" && root.playing
    readonly property string artUrl: root.hasPlayer ? String(MprisController.effectiveArtUrl(root.player) ?? "") : ""
    readonly property int playerCount: (MprisController.selectablePlayers ?? []).length
    readonly property bool multiPlayer: root.playerCount > 1
    property int _tick: 0

    component TransportBtn: Rectangle {
        id: tBtn
        property string icon: ""
        property bool activeState: false
        property bool primary: false
        property bool canClick: true
        property int btnSize: 32
        property int iconSize: SilkStyle.typeTitle
        signal triggered()

        implicitWidth: btnSize
        implicitHeight: btnSize
        radius: btnSize / 2
        opacity: canClick ? 1.0 : 0.38
        color: primary
            ? SilkStyle.colorCrimson
            : (activeState ? SilkStyle.fillActive : (tMa.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet))
        border.width: 1
        border.color: primary
            ? (tMa.containsMouse ? SilkStyle.colorSilk : SilkStyle.colorCrimson)
            : (activeState || tMa.containsMouse ? SilkStyle.colorAmber : SilkStyle.colorThread)

        Text {
            anchors.centerIn: parent
            text: tBtn.icon
            font.family: SilkStyle.fontIcon
            font.pixelSize: tBtn.iconSize
            color: tBtn.primary ? SilkStyle.colorSilk : (tBtn.activeState ? SilkStyle.colorAmber : SilkStyle.colorSilk)
        }

        MouseArea {
            id: tMa
            anchors.fill: parent
            enabled: tBtn.canClick
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tBtn.triggered()
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.activeTicking
        onTriggered: root._tick++
    }

    readonly property real trackLength: root.hasPlayer
        ? Math.max(0, Number(MprisController.lengthOf(root.player) ?? 0))
        : 0
    readonly property real trackPosition: {
        const _t = root._tick
        if (!root.hasPlayer) return 0
        const pos = Number(MprisController.positionOf(root.player) ?? 0)
        return Number.isFinite(pos) ? Math.max(0, pos) : 0
    }
    readonly property real progressFraction: (root.trackLength > 0 && !root.liveStream)
        ? Math.max(0, Math.min(1, root.trackPosition / root.trackLength))
        : 0

    function formatSeconds(sec: real): string {
        if (!Number.isFinite(sec) || sec < 0) return "0:00"
        const total = Math.floor(sec)
        const mins = Math.floor(total / 60)
        const rem = total % 60
        return mins + ":" + (rem < 10 ? "0" + rem : String(rem))
    }

    function cycleLoop(): void {
        if (!MprisController.loopSupported) return
        if (MprisController.loopState === MprisLoopState.None)
            MprisController.setLoopState(MprisLoopState.Playlist)
        else if (MprisController.loopState === MprisLoopState.Playlist)
            MprisController.setLoopState(MprisLoopState.Track)
        else
            MprisController.setLoopState(MprisLoopState.None)
    }

    spacing: 10

    // Empty state when no MPRIS player is active
    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: !root.hasPlayer
        spacing: 6

        Item { Layout.fillHeight: true }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "music_off"
            font.family: SilkStyle.fontIcon
            font.pixelSize: SilkStyle.typeTitle
            color: SilkStyle.colorMute
        }
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: Translation.tr("No active media player")
            font.family: SilkStyle.fontBody
            font.pixelSize: SilkStyle.typeMeta
            color: SilkStyle.colorMute
        }
        Item { Layout.fillHeight: true }
    }

    // Active MPRIS player view
    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: root.hasPlayer
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            // Bounded 96x96 async album cover with MusicDisc fallback
            Item {
                Layout.preferredWidth: 52
                Layout.preferredHeight: 52

                MusicDisc {
                    anchors.centerIn: parent
                    visible: coverArt.status !== Image.Ready
                    spinning: root.activeTicking && visible
                    size: 52
                }

                Rectangle {
                    anchors.fill: parent
                    visible: coverArt.status === Image.Ready
                    radius: SilkStyle.radiusRow
                    clip: true
                    color: SilkStyle.colorVoid
                    border.width: 1
                    border.color: SilkStyle.colorPanelBorder

                    Image {
                        id: coverArt
                        anchors.fill: parent
                        asynchronous: true
                        cache: true
                        sourceSize: Qt.size(96, 96)
                        fillMode: Image.PreserveAspectCrop
                        source: root.artUrl
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        Layout.fillWidth: true
                        text: root.hasPlayer
                            ? (MprisController.titleOf(root.player) || Translation.tr("Unknown track"))
                            : ""
                        font.family: SilkStyle.fontDisplay
                        font.pixelSize: SilkStyle.typeLabel
                        font.weight: Font.DemiBold
                        color: SilkStyle.colorSilk
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        visible: root.multiPlayer
                        implicitWidth: switchRow.implicitWidth + 12
                        implicitHeight: 22
                        radius: SilkStyle.radiusChip
                        color: switchMa.containsMouse ? SilkStyle.fillActive : SilkStyle.fillQuiet
                        border.width: 1
                        border.color: switchMa.containsMouse ? SilkStyle.colorAmber : SilkStyle.colorThread

                        RowLayout {
                            id: switchRow
                            anchors.centerIn: parent
                            spacing: 4
                            Text {
                                text: "swap_horiz"
                                font.family: SilkStyle.fontIcon
                                font.pixelSize: SilkStyle.typeMeta
                                color: SilkStyle.colorAmber
                            }
                            Text {
                                text: String(MprisController.playerDisplayName(root.player) || Translation.tr("Player"))
                                font.family: SilkStyle.fontMono
                                font.pixelSize: SilkStyle.typeMicro
                                color: SilkStyle.colorBone
                            }
                        }

                        MouseArea {
                            id: switchMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: MprisController.stepPlayer(1)
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: root.hasPlayer
                        ? (MprisController.artistOf(root.player) || Translation.tr("Unknown artist"))
                        : ""
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeMeta
                    color: SilkStyle.colorMute
                    elide: Text.ElideRight
                }
            }
        }

        // Progress track + timestamps
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Item {
                id: seekBar
                Layout.fillWidth: true
                implicitHeight: 12

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 4
                    radius: 2
                    color: ColorUtils.applyAlpha(SilkStyle.colorSilk, 0.16)

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: Math.max(0, Math.min(parent.width, parent.width * root.progressFraction))
                        radius: 2
                        color: SilkStyle.colorAmber
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: root.hasPlayer && !root.liveStream && root.trackLength > 0
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: mouse => {
                        if (seekBar.width <= 0) return
                        const ratio = Math.max(0, Math.min(1, mouse.x / seekBar.width))
                        MprisController.seek(root.player, ratio * root.trackLength)
                        root._tick++
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: root.liveStream ? Translation.tr("Live") : root.formatSeconds(root.trackPosition)
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeMicro
                    color: SilkStyle.colorMute
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: root.liveStream ? "—" : root.formatSeconds(root.trackLength)
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeMicro
                    color: SilkStyle.colorMute
                }
            }
        }

        // Transport controls (shuffle, prev, play/pause, next, loop)
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 10

            TransportBtn {
                btnSize: 28
                iconSize: SilkStyle.typeLabel
                icon: "shuffle"
                activeState: MprisController.hasShuffle
                canClick: MprisController.shuffleSupported
                onTriggered: MprisController.setShuffle(!MprisController.hasShuffle)
            }
            TransportBtn {
                icon: "skip_previous"
                canClick: MprisController.canGoPrevious
                onTriggered: MprisController.previous()
            }
            TransportBtn {
                btnSize: 38
                primary: true
                icon: root.playing ? "pause" : "play_arrow"
                canClick: MprisController.canTogglePlaying
                onTriggered: MprisController.togglePlaying()
            }
            TransportBtn {
                icon: "skip_next"
                canClick: MprisController.canGoNext
                onTriggered: MprisController.next()
            }
            TransportBtn {
                btnSize: 28
                iconSize: SilkStyle.typeLabel
                icon: MprisController.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"
                activeState: MprisController.loopState !== MprisLoopState.None
                canClick: MprisController.loopSupported
                onTriggered: root.cycleLoop()
            }
        }
    }
}
