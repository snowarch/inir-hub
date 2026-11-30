pragma ComponentBehavior: Bound

// The seek bar with its two times, and previous / play-pause / next.

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.modules.common
import qs.modules.ii.kit
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.services

ColumnLayout {
    id: root

    property MprisPlayer player: null
    property bool isYtMusic: false
    property bool playing: false
    property real position: 0
    property real length: 0
    property bool live: false
    property var points: []
    property real ceiling: 100

    readonly property bool canSeek: root.isYtMusic ? YtMusic.canSeek : ((root.player?.canSeek ?? false) && !root.live)
    readonly property bool canPrevious: root.isYtMusic ? YtMusic.canGoPrevious : MprisController.canGoPreviousForPlayer(root.player)
    readonly property bool canNext: root.isYtMusic ? YtMusic.canGoNext : MprisController.canGoNextForPlayer(root.player)

    function seekTo(seconds: real): void {
        if (root.isYtMusic) YtMusic.seek(seconds)
        else MprisController.seek(root.player, seconds)
    }
    function togglePlaying(): void {
        if (root.isYtMusic) YtMusic.togglePlaying()
        else root.player?.togglePlaying()
    }

    // Square-ish plates of the same quiet colour; the icon wakes on hover (play-pause in the accent).
    component TransportButton: RippleButton {
        id: button
        property string iconName: ""
        property bool primary: false
        implicitWidth: button.primary ? 44 : 32
        implicitHeight: button.implicitWidth
        buttonRadius: SidebarStyle.radiusSmall
        colBackground: SidebarStyle.plate
        colBackgroundHover: SidebarStyle.plateHover
        colRipple: Appearance.colors.colLayer2Active
        opacity: button.enabled ? 1 : 0.4
        contentItem: MaterialSymbol {
            horizontalAlignment: Text.AlignHCenter
            text: button.iconName
            fill: 1
            iconSize: button.primary ? Appearance.font.pixelSize.huge : Appearance.font.pixelSize.normal
            color: button.primary ? (button.hovered ? SidebarStyle.accent : SidebarStyle.text)
                : (button.hovered ? SidebarStyle.text : SidebarStyle.subtext)
            Behavior on color { ColorAnimation { duration: 200 } }
        }
    }

    spacing: 2

    SeekBar {
        Layout.fillWidth: true
        position: root.position
        length: root.length
        canSeek: root.canSeek
        playing: root.playing
        points: root.points
        ceiling: root.ceiling
        onSeekRequested: seconds => root.seekTo(seconds)
    }

    RowLayout {
        Layout.fillWidth: true
        StyledText {
            text: StringUtils.friendlyTimeForSeconds(root.position)
            font.pixelSize: Appearance.font.pixelSize.smaller
            font.family: Appearance.font.family.numbers
            color: SidebarStyle.subtext
        }
        Item { Layout.fillWidth: true }
        StyledText {
            text: root.live ? Translation.tr("Live") : StringUtils.friendlyTimeForSeconds(root.length)
            font.pixelSize: Appearance.font.pixelSize.smaller
            font.family: Appearance.font.family.numbers
            color: SidebarStyle.subtext
        }
    }

    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: 18

        TransportButton {
            iconName: "skip_previous"
            enabled: root.canPrevious
            onClicked: root.isYtMusic ? YtMusic.playPrevious() : MprisController.previousForPlayer(root.player)
        }
        TransportButton {
            iconName: root.playing ? "pause" : "play_arrow"
            primary: true
            enabled: !!root.player
            onClicked: root.togglePlaying()
        }
        TransportButton {
            iconName: "skip_next"
            enabled: root.canNext
            onClicked: root.isYtMusic ? YtMusic.playNext(false) : MprisController.nextForPlayer(root.player)
        }
    }
}
