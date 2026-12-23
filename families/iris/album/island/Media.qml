pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Mpris
import qs
import qs.services
import qs.services.deferred
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.shared.mediaControls.components
import qs.modules.iris.state
import qs.modules.iris.style
import qs.modules.iris.components
import qs.modules.iris.bar.island
import qs.modules.iris.album.kit

// Now Playing in Album's Island: the cover as large as the page, its song under it, one line for the time and three keys.
// The words take the cover's place and it steps aside beside the title; everything wears the cover's own colours. An
// episode, or nothing playing, is the engine's page.
Item {
    id: page

    property var island: null
    readonly property real d: IrisStyle.density
    readonly property var player: page.island?.player ?? null
    readonly property bool current: page.island?.effectivePage === "media"
    readonly property bool open: page.current && (page.island?.visualExpanded ?? false)
    readonly property bool plain: !(page.island?.hasMedia ?? false) || AnimeWatch.ownsPlayer(page.player)
    readonly property var blocks: Array.from(Config.options?.iris?.bar?.mediaBlocks ?? ["player", "timeline", "transport", "levels", "players"])
    function has(kind: string): bool { return page.blocks.includes(kind) }
    readonly property var tone: IrisTone.song
    implicitHeight: page.plain ? engine.item?.implicitHeight ?? 0 : body.implicitHeight

    Loader {
        id: engine
        width: page.width
        active: page.plain && page.island !== null
        sourceComponent: IslandMediaPage { width: page.width; island: page.island }
    }

    PlayerBase {
        id: media
        player: page.player
        positionUpdatesActive: page.open
    }
    readonly property bool lyrics: Config.options?.iris?.album?.lyrics ?? false
    property real turn: page.lyrics ? 1 : 0
    Behavior on turn { enabled: page.open && IrisStyle.motionEnabled; NumberAnimation { duration: IrisStyle.duration(520); easing.type: Easing.BezierSpline; easing.bezierCurve: IrisStyle.moveCurve } }
    function between(a: real, b: real): real { return a + (b - a) * page.turn }
    readonly property var streams: {
        const groups = []
        for (const node of (Audio.outputAppNodes ?? [])) {
            if (!node?.audio) continue
            const name = Audio.appNodeDisplayName(node)
            const group = groups.find(g => g.name === name)
            if (group) group.nodes.push(node)
            else groups.push({ name: name, nodes: [node] })
        }
        return groups
    }

    component Mark: AlbumMark { ink: on ? page.tone.spark : page.tone.ink }
    component Time: AlbumWords { voice: "small"; color: page.tone.ink3; font.features: ({ "tnum": 1 }) }

    Column {
        id: body
        visible: !page.plain
        width: page.width
        spacing: Math.round(10 * page.d)

        Item {
            id: stage
            readonly property real side: Math.min(parent.width, Math.round(292 * page.d))
            readonly property real small: Math.round(56 * page.d)
            readonly property real words: Math.round(46 * page.d)
            width: parent.width
            height: stage.side + Math.round(16 * page.d) + stage.words
            visible: page.has("player")

            IrisArtwork {
                id: cover
                readonly property real beat: (media.effectiveIsPlaying ? 1 : 0.86) + (media.effectiveIsPlaying ? 0 : 0.14) * page.turn
                property real breath: beat
                Behavior on breath { enabled: page.open; NumberAnimation { duration: IrisStyle.duration(560); easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
                width: Math.round(page.between(stage.side, stage.small))
                height: width
                x: Math.round(page.between((stage.width - stage.side) / 2, 0))
                y: 0
                scale: cover.breath
                source: MediaArtwork.displaySource
                decodeSize: Math.ceil(stage.side * 2)
                radius: Math.round(page.between(10, 6) * page.d)
                opacity: page.island?.coverFlightItem?.hides(cover) ? 0 : 1
                Component.onCompleted: if (page.island) page.island.pageCover = cover
                Connections { target: page; function onIslandChanged(): void { if (page.island) page.island.pageCover = cover } }
                TapHandler { onTapped: if (page.player?.canRaise) page.player.raise() }
                DragHandler {
                    target: null
                    yAxis.enabled: false
                    onActiveChanged: if (!active && Math.abs(translation.x) > 24 * page.d) { if (translation.x < 0) media.next(); else media.previous() }
                }
            }
            Column {
                id: name
                x: Math.round(page.between(0, stage.small + 14 * page.d))
                y: Math.round(page.between(stage.side + 16 * page.d, (stage.small - height) / 2))
                width: stage.width - x - Math.round(40 * page.d)
                spacing: Math.round(1 * page.d) // iris-literal: a title and its artist sit tight, as on a sleeve
                IrisMarquee {
                    width: parent.width
                    text: StringUtils.cleanMusicTitle(media.effectiveTitle ?? "")
                    color: page.tone.ink
                    pixelSize: IrisStyle.typeTitle
                    weight: Font.Bold
                    running: page.open
                }
                IrisMarquee {
                    width: parent.width
                    text: media.effectiveArtist ?? ""
                    color: page.tone.spark
                    pixelSize: IrisStyle.typeHeadline
                    running: page.open
                }
            }
            // The app that plays it: a tap brings it forward.
            IrisImage {
                anchors.right: parent.right
                y: name.y + Math.round((name.height - height) / 2)
                width: Math.round(24 * page.d)
                height: width
                decodeWidth: width
                decodeHeight: width
                source: {
                    const p = page.player
                    if (!p) return ""
                    const bus = String(p.dbusName ?? "").replace("org.mpris.MediaPlayer2.", "").split(".")[0]
                    return AppSearch.iconSource([String(p.desktopEntry ?? ""), AppSearch.guessIcon(String(p.identity ?? "")), AppSearch.guessIcon(bus)], "")
                }
                TapHandler { cursorShape: Qt.PointingHandCursor; onTapped: if (page.player?.canRaise) page.player.raise() }
            }
            AlbumVerse {
                y: stage.small + Math.round(12 * page.d)
                width: parent.width
                height: parent.height - y
                live: page.open && page.lyrics
                visible: page.turn > 0.02
                opacity: Math.max(0, page.turn * 2 - 1)
                ink: page.tone.ink
                size: Math.round(IrisStyle.typeDotS * 0.96)
                onSeekRequested: seconds => media.seek(seconds)
            }
        }

        Column {
            width: parent.width
            visible: page.has("timeline") && (media.effectiveLength > 0 || media.effectiveIsLive)
            AlbumLevel {
                width: parent.width
                seekable: media.effectiveCanSeek && !media.effectiveIsLive
                value: media.effectiveIsLive ? 1 : media.effectiveLength > 0 ? media.effectivePosition / media.effectiveLength : 0
                ink: page.tone.ink
                track: page.tone.line
                onSeeked: next => media.seek(next * media.effectiveLength)
            }
            Item {
                width: parent.width
                height: left.height
                Time {
                    id: left
                    Binding on text { when: media.positionUpdatesActive; value: page.island?.clockText(media.effectivePosition) ?? ""; restoreMode: Binding.RestoreNone }
                }
                Time {
                    anchors.right: parent.right
                    text: media.effectiveIsLive ? Translation.tr("Live") : "−" + (page.island?.clockText(Math.max(0, media.effectiveLength - media.effectivePosition)) ?? "")
                }
            }
        }

        Item {
            width: parent.width
            height: keys.height
            visible: page.has("transport")
            Mark {
                anchors.verticalCenter: parent.verticalCenter
                size: Math.round(19 * page.d)
                visible: page.player?.shuffleSupported ?? false
                on: page.player?.shuffle ?? false
                glyph: "shuffle"
                label: Translation.tr("Shuffle")
                onClicked: page.player.shuffle = !on
            }
            Row {
                id: keys
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Math.round(16 * page.d)
                Mark {
                    anchors.verticalCenter: parent.verticalCenter
                    size: Math.round(34 * page.d)
                    glyph: "fast_rewind"
                    label: Translation.tr("Previous track")
                    enabled: media.effectiveCanGoPrevious
                    onClicked: media.previous()
                }
                Mark {
                    anchors.verticalCenter: parent.verticalCenter
                    size: Math.round(46 * page.d)
                    implicitWidth: Math.round(64 * page.d)
                    glyph: media.effectiveIsPlaying ? "pause" : "play_arrow"
                    label: media.effectiveIsPlaying ? Translation.tr("Pause") : Translation.tr("Play")
                    onClicked: media.togglePlaying()
                }
                Mark {
                    anchors.verticalCenter: parent.verticalCenter
                    size: Math.round(34 * page.d)
                    glyph: "fast_forward"
                    label: Translation.tr("Next track")
                    enabled: media.effectiveCanGoNext
                    onClicked: media.next()
                }
            }
            Mark {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                size: Math.round(19 * page.d)
                readonly property int loop: page.player?.loopState ?? MprisLoopState.None
                visible: page.player?.loopSupported ?? false
                on: loop !== MprisLoopState.None
                glyph: loop === MprisLoopState.Track ? "repeat_one" : "repeat"
                label: Translation.tr("Repeat")
                onClicked: page.player.loopState = loop === MprisLoopState.None ? MprisLoopState.Playlist
                    : loop === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
            }
        }

        Item {
            width: parent.width
            height: loud.height
            visible: page.has("levels") && Audio.defaultSink !== null
            MaterialSymbol {
                id: soft
                anchors.verticalCenter: parent.verticalCenter
                text: "volume_mute"
                fill: 1
                iconSize: Math.round(16 * page.d)
                color: page.tone.ink3
            }
            AlbumLevel {
                id: loud
                anchors.left: soft.right
                anchors.leftMargin: Math.round(8 * page.d)
                anchors.right: full.left
                anchors.rightMargin: Math.round(10 * page.d)
                value: Audio.value ?? 0
                ink: page.tone.ink
                track: page.tone.line
                onMoved: next => Audio.setSinkVolume(next)
            }
            MaterialSymbol {
                id: full
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: "volume_up"
                fill: 1
                iconSize: Math.round(16 * page.d)
                color: page.tone.ink3
            }
        }

        // Every app that sounds, when more than one does.
        Column {
            width: parent.width
            visible: page.has("levels") && page.streams.length > 1
            spacing: Math.round(4 * page.d)
            Repeater {
                model: page.has("levels") && page.streams.length > 1 ? page.streams.slice(0, 4) : []
                Item {
                    id: app
                    required property var modelData
                    readonly property var nodes: Array.from(app.modelData?.nodes ?? [])
                    width: parent.width
                    height: Math.round(26 * page.d)
                    IrisImage {
                        id: icon
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.round(20 * page.d)
                        height: width
                        decodeWidth: width
                        decodeHeight: width
                        source: app.nodes.length > 0 ? MprisController.streamIconSource(app.nodes[0], "audio-x-generic") : ""
                    }
                    AlbumWords {
                        id: called
                        anchors.left: icon.right
                        anchors.leftMargin: Math.round(10 * page.d)
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.round(112 * page.d)
                        voice: "detail"
                        color: page.tone.ink2
                        text: String(app.modelData?.name ?? "")
                    }
                    AlbumLevel {
                        anchors.left: called.right
                        anchors.leftMargin: Math.round(10 * page.d)
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        value: Math.min(1, Math.max(0, ...app.nodes.map(node => Number(node?.audio?.volume) || 0)))
                        ink: page.tone.ink2
                        track: page.tone.line
                        onMoved: next => app.nodes.forEach(node => { if (node?.audio) node.audio.volume = next })
                    }
                }
            }
        }

        Item {
            width: parent.width
            height: foot.height
            Row {
                id: foot
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Math.round(56 * page.d)
                Mark {
                    glyph: "lyrics"
                    size: Math.round(20 * page.d)
                    on: page.lyrics
                    label: Translation.tr("Lyrics")
                    onClicked: Config.setNestedValue("iris.album.lyrics", !page.lyrics)
                }
                Mark {
                    readonly property string device: IrisStyle.soundDeviceGlyph(Audio.defaultSink, false)
                    glyph: device === "speaker" ? "airplay" : device
                    size: Math.round(20 * page.d)
                    visible: Audio.defaultSink !== null
                    label: Translation.tr("Sound output")
                    onClicked: {
                        page.island.expanded = false
                        IrisState.bubbleCardRequest = ""
                        IrisState.bubbleCardRequest = "sound"
                    }
                }
                Mark {
                    readonly property var players: (MprisController.displayPlayers ?? []).filter(p => p)
                    visible: page.has("players") && players.length > 1
                    glyph: "queue_music"
                    size: Math.round(20 * page.d)
                    readonly property var follows: players[(players.indexOf(page.player) + 1) % Math.max(1, players.length)]
                    label: Translation.tr("Control %1").arg(follows?.identity ?? "")
                    onClicked: MprisController.setActivePlayer(follows)
                }
            }
        }
    }
}
