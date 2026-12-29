pragma ComponentBehavior: Bound

// The card: the record and the track on top; below them the equalizer or the lyrics, picked by tabs.
// The background is the blurred wallpaper, the way the bar and Material's glass panels draw it. Every colour, corner and font comes from Appearance,
// so each Material global style (material, cards, aurora, inir, angel, zzz, cookie, regalia,
// editorial) dresses it the way it dresses the family's own surfaces. Under iRiS, IrisStyle does (see Skin).

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.services

FocusScope {
    id: root

    property string tab: "lyrics"
    signal tabRequested(string name)
    signal closeRequested()

    readonly property MprisPlayer player: MprisController.activePlayer
    readonly property bool isYtMusic: !!root.player
        && ((YtMusic.mpvPlayer && root.player === YtMusic.mpvPlayer) || MprisController._isYtMusicMpv(root.player))
    readonly property string title: root.isYtMusic ? YtMusic.currentTitle : (MprisController.titleOf(root.player) ?? "")
    readonly property string artist: root.isYtMusic ? YtMusic.currentArtist : (MprisController.artistOf(root.player) ?? "")
    readonly property string artUrl: root.isYtMusic ? YtMusic.currentThumbnail : MprisController.effectiveArtUrl(root.player)
    readonly property bool playing: root.isYtMusic ? YtMusic.isPlaying : (root.player?.isPlaying ?? false)
    readonly property real length: root.isYtMusic ? YtMusic.currentDuration : MprisController.lengthOf(root.player)
    readonly property real position: root.isYtMusic ? YtMusic.currentPosition : MprisController.positionOf(root.player)
    readonly property bool live: !root.isYtMusic && MprisController.isLive(root.player)
    readonly property string playerName: root.isYtMusic ? "YT Music" : String(root.player?.identity ?? "")

    readonly property real cardRadius: Skin.cardRadius
    readonly property int pad: 18 // literal: the card's inner gutter, same as Material's media popups

    // The reveal: 0 hidden, 1 shown. Parts come in one after another (stage), and leave together, faster.
    property bool revealed: false
    property real intro: root.revealed ? 1 : 0
    Behavior on intro { NumberAnimation { duration: root.revealed ? 800 : 240; easing.type: Easing.OutCubic } }
    function stage(start: real, span: real): real { return Math.max(0, Math.min(1, (root.intro - start) / span)) }
    opacity: root.stage(0, 0.3)
    transform: Scale { xScale: 0.96 + 0.04 * root.intro; yScale: xScale }

    implicitWidth: 560 // literal: room for the record beside a two-line title, and ten bands below
    implicitHeight: body.implicitHeight + root.pad * 2

    // One cava stream for the ring and the seek bar, held only while the card is on screen and playing.
    CavaProcess {
        id: cava
        active: root.visible && root.playing
        sampleCount: 30
    }

    // The bass, from cava's lowest points, eased (fast up, slow down) so glows pulse on the beat and fade between.
    property real bass: 0
    FrameAnimation {
        running: root.visible && root.playing
        onRunningChanged: if (!running) root.bass = 0
        onTriggered: {
            const p = cava.points, top = Math.max(1, cava.normalizationCeiling)
            let sum = 0
            for (let i = 0; i < 4; i++) sum += (p[i] || 0) // literal: the 4 lowest of 30 points are the bass
            const target = Math.sqrt(Math.min(1, sum / 4 / top)) // lift quiet tracks so the pulse still shows
            root.bass += (target - root.bass) * Math.min(1, frameTime * (target > root.bass ? 20 : 5))
        }
    }

    Keys.onEscapePressed: root.closeRequested()
    Keys.onSpacePressed: {
        if (root.isYtMusic) YtMusic.togglePlaying()
        else root.player?.togglePlaying()
    }
    Keys.onLeftPressed: {
        const canSeek = root.isYtMusic ? YtMusic.canSeek : ((root.player?.canSeek ?? false) && !root.live)
        if (!canSeek || root.length <= 0) return
        const target = Math.max(0, root.position - 5)
        if (root.isYtMusic) YtMusic.seek(target)
        else MprisController.seek(root.player, target)
    }
    Keys.onRightPressed: {
        const canSeek = root.isYtMusic ? YtMusic.canSeek : ((root.player?.canSeek ?? false) && !root.live)
        if (!canSeek || root.length <= 0) return
        const target = Math.min(root.length, root.position + 5)
        if (root.isYtMusic) YtMusic.seek(target)
        else MprisController.seek(root.player, target)
    }

    // Quickshell only refreshes an MPRIS position when asked; ask while the card is on screen and playing.
    Timer {
        interval: 500
        repeat: true
        running: root.visible && root.playing && !root.isYtMusic
        onTriggered: root.player?.positionChanged()
    }

    // The card's surface, dressed by the global style (Skin): angel's offset shadow, glass over the blurred
    // wallpaper for aurora and angel, regalia's plate, editorial's paper stack, a plain layer for the rest.
    // Under iRiS, Waffle, NiHiL and ANSi, each family's host window draws its own native surface.
    Item {
        anchors.fill: parent
        visible: Skin.material
        StyledRectangularShadow {
            target: surface
            visible: Boolean((Appearance.angelEverywhere || Appearance.shadowEverywhere) && !Appearance.gameModeMinimal)
        }
        GlassBackground {
            anchors.fill: parent
            visible: Skin.glass
            radius: root.cardRadius
            forceBackdrop: true
            followWindow: true
            fallbackColor: Appearance.colors.colLayer0
        }
        RegaliaPlate {
            anchors.fill: parent
            visible: Boolean(Appearance.regaliaEverywhere)
            fillColor: Appearance.regalia.bg0
            radius: root.cardRadius
            inset: Appearance.regalia.panelInset
            deepFrame: true
            glassEnabled: true
        }
        EditorialPaperStack {
            anchors.fill: parent
            visible: Boolean(Appearance.editorialEverywhere && Appearance.editorial.paperStack)
            faceColor: Appearance.editorial.paper
            radius: root.cardRadius
        }
        Rectangle {
            id: surface
            anchors.fill: parent
            radius: root.cardRadius
            color: Skin.glass ? "transparent" : Skin.cardColor
            border.width: Skin.borderWidth
            border.color: Skin.borderColor
        }
    }
    // Soft lights drifting under the content, brighter on the bass (same signature glow across all 5 families).
    Glow {
        anchors.fill: parent
        radius: root.cardRadius
        bass: root.bass
        running: root.visible
        opacity: root.stage(0.15, 0.5)
    }

    // Absorb clicks on empty card space so they never fall through to the window backdrop.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
    }

    ColumnLayout {
        id: body
        anchors { fill: parent; margins: root.pad }
        spacing: 14

        RowLayout {
            Layout.fillWidth: true
            spacing: 18

            VinylCover {
                id: vinyl
                readonly property real s: root.stage(0.1, 0.45)
                opacity: vinyl.s
                transform: [
                    Rotation { origin.x: vinyl.width / 2; origin.y: vinyl.height / 2; angle: -40 * (1 - vinyl.s) },
                    Translate { x: -36 * (1 - vinyl.s) }
                ]
                Layout.preferredWidth: 224 // literal: the record, about the size of Serpantinum's
                Layout.preferredHeight: 224
                artUrl: root.artUrl
                spinning: root.playing
                progress: root.length > 0 ? Math.max(0, Math.min(1, root.position / root.length)) : 0
                points: cava.points
                ceiling: cava.normalizationCeiling
                bass: root.bass
            }

            ColumnLayout {
                id: trackInfo
                readonly property real s: root.stage(0.2, 0.45)
                opacity: trackInfo.s
                transform: Translate { y: 10 * (1 - trackInfo.s) }
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 6

                StyledText {
                    Layout.fillWidth: true
                    text: root.player ? (root.title || Skin.say(Translation.tr("Unknown title"))) : Skin.say(Translation.tr("Nothing is playing"))
                    font.family: Skin.fontMain
                    font.pixelSize: Appearance.font.pixelSize.larger
                    font.weight: Font.DemiBold
                    color: Skin.text
                    elide: Text.ElideRight
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: root.artist.length > 0 ? Skin.say(Translation.tr("By %1").arg(root.artist)) : ""
                    font.family: Skin.fontMain
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: Skin.subtext
                    elide: Text.ElideRight
                }
                Rectangle {
                    visible: root.playerName.length > 0
                    implicitWidth: chipText.implicitWidth + 20
                    implicitHeight: chipText.implicitHeight + 8
                    radius: Skin.radiusSmall
                    color: Skin.plate
                    border.width: Skin.ansi ? 1 : 0
                    border.color: Skin.outline
                    StyledText {
                        id: chipText
                        anchors.centerIn: parent
                        text: Skin.ansi
                            ? `[ ${Skin.say(Translation.tr("Via %1").arg(root.playerName))} ]`
                            : Skin.say(Translation.tr("Via %1").arg(root.playerName))
                        font.family: Skin.fontMain
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        color: Skin.ansi ? Skin.accent : Skin.text
                    }
                }

                Transport {
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    player: root.player
                    isYtMusic: root.isYtMusic
                    playing: root.playing
                    position: root.position
                    length: root.length
                    live: root.live
                    points: cava.points
                    ceiling: cava.normalizationCeiling
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Skin.outline
            opacity: 0.6 // literal: a hairline, quieter than the outline token
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            TabSwitch {
                opacity: root.stage(0.35, 0.4)
                current: root.tab
                onPicked: name => root.tabRequested(name)
            }

            Item { Layout.fillWidth: true }

            DeckStylePicker {
                id: deckPicker
                opacity: root.stage(0.35, 0.4)
                onExpandedChanged: if (deckPicker.expanded) posPicker.expanded = false
            }

            PositionPicker {
                id: posPicker
                opacity: root.stage(0.35, 0.4)
                onExpandedChanged: if (posPicker.expanded) deckPicker.expanded = false
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 290 // literal: ten bands with their presets, or nine lyric lines

            LyricsTab {
                anchors.fill: parent
                opacity: root.stage(0.4, 0.45)
                visible: root.tab === "lyrics"
                active: root.visible && root.tab === "lyrics"
                hasPlayer: !!root.player
                canSeek: root.isYtMusic ? YtMusic.canSeek : ((root.player?.canSeek ?? false) && !root.live)
                onSeekRequested: seconds => root.isYtMusic ? YtMusic.seek(seconds) : MprisController.seek(root.player, seconds)
            }
            EqualizerPane {
                anchors.fill: parent
                visible: root.tab === "equalizer"
                shown: root.visible && root.tab === "equalizer"
                opacity: root.stage(0.4, 0.45)
                intro: root.intro
                bass: root.bass
            }
        }
    }
}
