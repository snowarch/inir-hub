pragma ComponentBehavior: Bound

// The lyrics as they are sung. The shell's LyricsService finds them and keeps the song's clock, its LyricsMath says
// when each word is sung; this lays them out for a whole screen.

import QtQuick
import QtQuick.Effects
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import "root:modules/common/functions/LyricsMath.js" as LyricsMath

Item {
    id: root

    property real d: 1
    property bool wanted: false
    property real previewAt: -1 // while the song's bar is dragged

    onWantedChanged: root.wanted ? LyricsService.subscribe(root) : LyricsService.unsubscribe(root)
    Component.onCompleted: if (root.wanted) LyricsService.subscribe(root)
    Component.onDestruction: LyricsService.unsubscribe(root)

    readonly property string song: (MprisController.titleOf(MprisController.activePlayer) ?? "") + "\n"
        + (MprisController.artistOf(MprisController.activePlayer) ?? "")
    readonly property string status: LyricsService.status
    readonly property var lines: root.status === "ok" ? LyricsService.lyricsLines : []
    readonly property bool instrumental: root.lines.length > 0 && LyricsMath.isNotice(root.lines)
    readonly property var stageLines: root.instrumental ? [] : LyricsMath.stage(root.lines)
    readonly property bool singing: root.stageLines.length > 0
    readonly property bool nothing: root.instrumental || ["not_found", "no_info", "error", "offline"].includes(root.status)

    property real songTime: 0
    FrameAnimation {
        property real since: 1
        running: root.visible && root.singing
        onTriggered: {
            since += frameTime
            if (since < 0.008) return // 120 a second is plenty on a faster screen
            since = 0
            root.songTime = root.previewAt >= 0 ? root.previewAt : LyricsService.clockAt(Date.now())
        }
    }
    readonly property real cursor: root.singing ? LyricsMath.cursor(root.stageLines, root.songTime, 0.45) : -1
    readonly property int at: Math.floor(root.cursor)
    readonly property real frac: root.cursor - root.at

    readonly property int center: 2 // lines kept above the sung one
    readonly property int bigSize: Math.round(64 * root.d)
    readonly property real lineGap: 26 * root.d

    FontMetrics { id: metrics; font.family: FamilyStyle.fontMain; font.pixelSize: root.bigSize; font.weight: FamilyStyle.weight(Font.Bold) }
    // As big as it goes in two rows
    function fit(text: string): int {
        const w = metrics.advanceWidth(text) / root.bigSize
        return Math.round(Math.max(38 * root.d, Math.min(root.bigSize, w > 0 ? root.width * 1.75 / w : root.bigSize)))
    }
    function strength(v: real): real {
        const a = Math.abs(v), s = LyricsMath.smooth
        // Lines to come are not sung yet and so fainter by themselves: they keep more
        if (v > 0) return a <= 1 ? 1 - 0.1 * s(a) : a <= 2 ? 0.9 - 0.35 * s(a - 1) : 0.55 * (1 - s(a - 2))
        return a <= 1 ? 1 - 0.4 * s(a) : a <= 2 ? 0.6 - 0.3 * s(a - 1) : 0.3 * (1 - s(a - 2))
    }
    // An instrumental part beside the sung line folds away: the line after it reads as the next one
    function gapFold(index: int): real {
        return root.stageLines[root.at - root.center + index]?.gap
            ? LyricsMath.smooth(Math.min(1, Math.abs(index - root.center - root.frac))) : 0
    }
    function readAt(index: int): real {
        let v = index - root.center - root.frac
        if (index > root.center) for (let j = root.center + 1; j < index; j++) v -= root.gapFold(j)
        else for (let j = index + 1; j < root.center; j++) v += root.gapFold(j)
        return v
    }

    Item {
        anchors.fill: parent
        visible: root.singing
        opacity: LyricsService.playing || root.previewAt >= 0 ? 1 : 0.55
        Behavior on opacity { NumberAnimation { duration: FamilyStyle.revealDuration } }
        // Keeps the words readable over a bright part of the picture
        layer.enabled: root.visible && root.singing
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: FamilyStyle.inkOnLight
            shadowOpacity: 0.55
            shadowBlur: 1
            blurMax: 24
            shadowVerticalOffset: 3 * root.d
        }
        Column {
            id: stack
            width: root.width
            // What is sung stays in the middle, on its way to the next line
            y: {
                void slots.count
                const a = slots.itemAt(root.center), b = slots.itemAt(root.center + 1)
                if (!a) return 0
                const ca = a.y + a.body / 2, cb = b ? b.y + b.body / 2 : ca
                return root.height / 2 - (ca + (cb - ca) * root.frac)
            }
            Repeater {
                id: slots
                model: root.singing ? root.center * 2 + 2 : 0
                WordLine {
                    id: slot
                    required property int index
                    d: root.d
                    width: root.width
                    entry: root.stageLines[root.at - root.center + slot.index] ?? null
                    place: root.readAt(slot.index)
                    away: Math.min(1, Math.abs(slot.index - root.center - root.frac))
                    pixel: root.fit(slot.text)
                    bigSize: root.bigSize
                    lineGap: root.lineGap
                    songTime: root.songTime
                    opacity: {
                        const top = stack.y + slot.y
                        const room = Math.min(top, root.height - top - slot.body) / (30 * root.d)
                        return slot.entry ? root.strength(slot.place) * slot.presence * LyricsMath.smooth(room) : 0
                    }
                }
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: !root.singing
        text: root.instrumental ? Translation.tr("Instrumental")
            : root.status === "offline" ? Translation.tr("Lyrics need an internet connection")
            : root.status === "error" ? Translation.tr("Could not get the lyrics")
            : root.nothing ? Translation.tr("No lyrics for this song") : Translation.tr("Looking for lyrics")
        color: FamilyStyle.onMedia
        font.family: FamilyStyle.fontMain
        font.pixelSize: Math.round(34 * root.d)
        font.weight: FamilyStyle.weight(Font.DemiBold)
    }
}
