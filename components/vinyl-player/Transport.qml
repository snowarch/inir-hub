pragma ComponentBehavior: Bound

// The seek bar with its two times, and previous / play-pause / next.

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.modules.common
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

    // Square-ish plates of the same quiet colour; in ANSi renders crisp bracketed terminal keys.
    component TransportButton: RippleButton {
        id: button
        property string iconName: ""
        property string ansiText: ""
        property bool primary: false
        implicitWidth: Skin.ansi ? (button.primary ? 54 : 42) : (button.primary ? 44 : 32)
        implicitHeight: Skin.ansi ? 32 : button.implicitWidth
        buttonRadius: Skin.radiusSmall
        colBackground: Skin.ansi
            ? (button.primary ? Skin.accent : (button.hovered ? Skin.plateHover : "transparent"))
            : Skin.plate
        colBackgroundHover: Skin.ansi
            ? (button.primary ? Skin.accent : Skin.accent)
            : Skin.plateHover
        colRipple: Skin.ripple
        opacity: button.enabled ? 1 : 0.4
        contentItem: Item {
            Rectangle {
                visible: Skin.ansi && !button.primary
                anchors.fill: parent
                color: "transparent"
                border.width: 1
                border.color: button.hovered ? Skin.accent : Skin.outline
            }
            Text {
                visible: Skin.ansi
                anchors.centerIn: parent
                text: button.ansiText
                textFormat: Text.PlainText
                font.family: Skin.fontMain
                font.pixelSize: Appearance.font.pixelSize.small
                font.weight: Font.Bold
                color: (button.primary || button.hovered) ? Skin.accentInk : Skin.text
                renderType: Text.NativeRendering
            }
            MaterialSymbol {
                visible: !Skin.ansi
                anchors.centerIn: parent
                horizontalAlignment: Text.AlignHCenter
                text: button.iconName
                fill: 1
                iconSize: button.primary ? Appearance.font.pixelSize.huge : Appearance.font.pixelSize.normal
                color: button.primary ? (button.hovered ? Skin.accent : Skin.text)
                    : (button.hovered ? Skin.text : Skin.subtext)
                Behavior on color { ColorAnimation { duration: 200 } }
            }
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
            font.family: Skin.fontNumbers
            color: Skin.subtext
        }
        Item { Layout.fillWidth: true }
        StyledText {
            text: root.live ? Skin.say(Translation.tr("Live")) : StringUtils.friendlyTimeForSeconds(root.length)
            font.pixelSize: Appearance.font.pixelSize.smaller
            font.family: Skin.fontNumbers
            color: Skin.subtext
        }
    }

    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: 18

        TransportButton {
            iconName: "skip_previous"
            ansiText: "[|<]"
            enabled: root.canPrevious
            onClicked: root.isYtMusic ? YtMusic.playPrevious() : MprisController.previousForPlayer(root.player)
        }
        TransportButton {
            iconName: root.playing ? "pause" : "play_arrow"
            ansiText: root.playing ? "[ || ]" : "[ > ]"
            primary: true
            enabled: !!root.player
            onClicked: root.togglePlaying()
        }
        TransportButton {
            iconName: "skip_next"
            ansiText: "[>|]"
            enabled: root.canNext
            onClicked: root.isYtMusic ? YtMusic.playNext(false) : MprisController.nextForPlayer(root.player)
        }
    }
}
