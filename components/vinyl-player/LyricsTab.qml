pragma ComponentBehavior: Bound

// Synced lyrics from the shell's LyricsService: the current line large and in the accent,
// the lines around it fading out, the list keeping the current one in the middle.

import QtQuick
import qs.modules.common
import qs.modules.common.widgets
import qs.services

Item {
    id: root

    // The service fetches only while someone holds it: hold it while this tab is on screen.
    property bool active: false
    property bool hasPlayer: false
    property bool canSeek: false
    // A click on a timed line asks the card to jump there.
    signal seekRequested(real seconds)

    readonly property var lines: LyricsService.lyricsLines
    readonly property int current: LyricsService.activeIndex
    readonly property string status: LyricsService.status
    readonly property bool hasLyrics: root.status === "ok" && root.lines.length > 0

    onActiveChanged: root.active ? LyricsService.subscribe(root) : LyricsService.unsubscribe(root)
    Component.onCompleted: if (root.active) LyricsService.subscribe(root)
    Component.onDestruction: LyricsService.unsubscribe(root)

    StyledText {
        anchors.centerIn: parent
        width: parent.width - 32
        visible: !root.hasLyrics
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        color: Skin.subtext
        font.family: Skin.fontMain
        font.pixelSize: Appearance.font.pixelSize.normal
        text: Skin.say(!root.hasPlayer ? Translation.tr("Play something to see its lyrics")
            : root.status === "loading" || root.status === "idle" ? Translation.tr("Looking for lyrics…")
            : root.status === "offline" ? Translation.tr("Lyrics need a connection")
            : Translation.tr("No lyrics for this track"))
    }

    ListView {
        id: list
        anchors.fill: parent
        visible: root.hasLyrics
        clip: true
        interactive: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.hasLyrics ? root.lines : []
        spacing: 6
        preferredHighlightBegin: height / 2 - 18
        preferredHighlightEnd: height / 2 + 18
        highlightRangeMode: ListView.ApplyRange
        highlightMoveDuration: Appearance.animation.elementMove.duration
        currentIndex: Math.max(0, root.current)

        delegate: StyledText {
            id: line
            required property var modelData
            required property int index
            readonly property int distance: Math.abs(line.index - root.current)
            width: ListView.view.width
            wrapMode: Text.WordWrap
            text: (Skin.ansi && line.index === root.current ? "▸ " : "") + (line.modelData.text || "♪")
            font.family: Skin.fontMain
            font.pixelSize: line.index === root.current ? Appearance.font.pixelSize.larger : Appearance.font.pixelSize.normal
            font.weight: line.index === root.current ? Font.Bold : Font.Medium
            color: line.index === root.current ? Skin.accent : Skin.text
            readonly property bool seekable: root.canSeek && typeof line.modelData.time === "number"
            opacity: line.index === root.current || lineMouse.containsMouse ? 1 : Math.max(0.25, 0.75 - line.distance * 0.15)
            Behavior on opacity { NumberAnimation { duration: Appearance.animation.elementMove.duration } }

            MouseArea {
                id: lineMouse
                anchors.fill: parent
                enabled: line.seekable
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.seekRequested(line.modelData.time)
            }
        }
    }
}
