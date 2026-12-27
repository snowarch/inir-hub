pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.services
import qs.modules.common.widgets
import "../state"

ConnectPlate {
    id: root
    readonly property real d: ConnectStyle.density
    readonly property bool hasTrack: AndroidState.mediaTitle.length > 0
    readonly property bool hasTimeline: AndroidState.mediaLength > 0
    readonly property bool hasVolume: AndroidState.mediaVolume >= 0
    readonly property bool multiPlayer: (AndroidState.mediaPlayers ?? []).length > 1

    property int displayPos: AndroidState.mediaPosition
    property bool draggingSeek: false
    property bool draggingVol: false
    property int dragVol: Math.max(0, AndroidState.mediaVolume)

    function formatTime(ms: int): string {
        const total = Math.max(0, Math.floor(ms / 1000))
        const h = Math.floor(total / 3600)
        const m = Math.floor((total % 3600) / 60)
        const s = total % 60
        const ss = s < 10 ? "0" + s : String(s)
        if (h > 0) {
            const mm = m < 10 ? "0" + m : String(m)
            return `${h}:${mm}:${ss}`
        }
        return `${m}:${ss}`
    }

    Connections {
        target: AndroidState
        function onMediaSynced(): void {
            if (!root.draggingSeek)
                root.displayPos = AndroidState.mediaPosition
        }
        function onMediaPlayingChanged(): void {
            if (!root.draggingSeek)
                root.displayPos = AndroidState.mediaPosition
        }
        function onMediaPositionChanged(): void {
            if (!root.draggingSeek)
                root.displayPos = AndroidState.mediaPosition
        }
        function onMediaVolumeChanged(): void {
            if (!root.draggingVol && AndroidState.mediaVolume >= 0)
                root.dragVol = AndroidState.mediaVolume
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: AndroidState.open && AndroidState.mediaPlaying && root.hasTimeline && !root.draggingSeek
        onTriggered: {
            if (root.displayPos + 1000 <= AndroidState.mediaLength)
                root.displayPos += 1000
        }
    }

    Layout.fillWidth: true
    implicitHeight: mainCol.implicitHeight + Math.round(18 * root.d)
    radius: ConnectStyle.radiusCard
    lit: AndroidState.mediaPlaying
    color: AndroidState.mediaPlaying ? ConnectStyle.tintFill(ConnectStyle.accent) : ConnectStyle.formPlate
    Behavior on color { ColorAnimation { duration: ConnectStyle.feedbackDuration } }

    ClippingRectangle {
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        visible: coverImg.status === Image.Ready

        Image {
            anchors.fill: parent
            source: AndroidState.mediaArtUrl
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(48, 48)
            asynchronous: true
            opacity: ConnectStyle.dark ? 0.14 : 0.10
        }
    }

    ColumnLayout {
        id: mainCol
        anchors.fill: parent
        anchors.margins: Math.round(9 * root.d)
        spacing: Math.round(8 * root.d)

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(9 * root.d)

            ClippingRectangle {
                Layout.preferredWidth: Math.round(42 * root.d)
                Layout.preferredHeight: Math.round(42 * root.d)
                Layout.alignment: Qt.AlignVCenter
                radius: ConnectStyle.compactRadius(10)
                color: ConnectStyle.fillQuiet

                ConnectSquircle {
                    anchors.fill: parent
                    visible: coverImg.status !== Image.Ready
                    glyph: AndroidState.mediaPlaying ? "equalizer" : "music_note"
                    tint: AndroidState.mediaPlaying ? ConnectStyle.accent : ConnectStyle.secondaryAccent
                }

                Image {
                    id: coverImg
                    anchors.fill: parent
                    source: AndroidState.mediaArtUrl
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: true
                    mipmap: true
                    visible: coverImg.status === Image.Ready
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.round(2 * root.d)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(5 * root.d)

                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: root.hasTrack
                            ? AndroidState.mediaTitle
                            : (AndroidState.connected ? Translation.tr("No media playing") : Translation.tr("Media"))
                        color: ConnectStyle.text
                        font.family: ConnectStyle.fontMain
                        font.pixelSize: ConnectStyle.typeMeta
                        font.weight: ConnectStyle.weight(Font.Bold)
                    }

                    ConnectPlate {
                        visible: AndroidState.mediaPlayer.length > 0
                        implicitWidth: playerRow.implicitWidth + Math.round(10 * root.d)
                        implicitHeight: Math.round(18 * root.d)
                        radius: ConnectStyle.compactRadius(9)
                        color: playerMouse.containsMouse && root.multiPlayer ? ConnectStyle.fillHover : ConnectStyle.fillQuiet

                        Row {
                            id: playerRow
                            anchors.centerIn: parent
                            spacing: Math.round(3 * root.d)

                            StyledText {
                                anchors.verticalCenter: parent.verticalCenter
                                text: AndroidState.mediaPlayer
                                color: ConnectStyle.subtext
                                font.family: ConnectStyle.fontMain
                                font.pixelSize: Math.max(8, Math.round(9.5 * root.d))
                                font.weight: ConnectStyle.weight(Font.DemiBold)
                            }

                            MaterialSymbol {
                                visible: root.multiPlayer
                                anchors.verticalCenter: parent.verticalCenter
                                text: "swap_horiz"
                                iconSize: Math.round(11 * root.d)
                                color: ConnectStyle.accent
                            }
                        }

                        MouseArea {
                            id: playerMouse
                            anchors.fill: parent
                            enabled: root.multiPlayer
                            hoverEnabled: true
                            cursorShape: root.multiPlayer ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: AndroidState.cycleMediaPlayer()
                        }
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: {
                        if (AndroidState.mediaArtist.length > 0) {
                            return AndroidState.mediaAlbum.length > 0
                                ? `${AndroidState.mediaArtist} • ${AndroidState.mediaAlbum}`
                                : AndroidState.mediaArtist
                        }
                        if (!AndroidState.connected)
                            return Translation.tr("Connect phone for media controls")
                        return AndroidState.mediaPlaying
                            ? Translation.tr("Playing on phone")
                            : Translation.tr("Playback controls")
                    }
                    color: ConnectStyle.subtext
                    font.family: ConnectStyle.fontMain
                    font.pixelSize: Math.max(9, Math.round(10 * root.d))
                }
            }

            Row {
                spacing: Math.round(4 * root.d)
                Layout.alignment: Qt.AlignVCenter

                Repeater {
                    model: [
                        { icon: "replay_10", cmd: "back10", show: AndroidState.mediaCanSeek && root.hasTimeline, primary: false },
                        { icon: "skip_previous", cmd: "prev", show: true, primary: false },
                        { icon: AndroidState.mediaPlaying ? "pause" : "play_arrow", cmd: "playpause", show: true, primary: true },
                        { icon: "skip_next", cmd: "next", show: true, primary: false },
                        { icon: "forward_10", cmd: "fwd10", show: AndroidState.mediaCanSeek && root.hasTimeline, primary: false }
                    ]

                    delegate: ConnectPlate {
                        id: mBtn
                        required property var modelData
                        readonly property bool isPrimary: Boolean(mBtn.modelData.primary)
                        visible: Boolean(mBtn.modelData.show)
                        implicitWidth: Math.round((mBtn.isPrimary ? 32 : 26) * root.d)
                        implicitHeight: Math.round((mBtn.isPrimary ? 32 : 26) * root.d)
                        radius: ConnectStyle.pillRadius(implicitHeight)
                        color: mBtn.isPrimary
                            ? (mMouse.containsMouse ? ConnectStyle.accentHover : ConnectStyle.accentFill)
                            : (mMouse.containsMouse ? ConnectStyle.fillHover : ConnectStyle.fillQuiet)
                        scale: mMouse.pressed ? ConnectStyle.pressScale(0.92) : 1.0
                        Behavior on scale { NumberAnimation { duration: ConnectStyle.feedbackDuration; easing.type: ConnectStyle.feedbackEasing } }
                        Behavior on color { ColorAnimation { duration: ConnectStyle.feedbackDuration } }

                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: mBtn.modelData.icon
                            iconSize: Math.round((mBtn.isPrimary ? 17 : 15) * root.d)
                            fill: mBtn.isPrimary ? 1 : 0
                            color: mBtn.isPrimary ? ConnectStyle.inkOnAccentFill : ConnectStyle.text
                        }

                        MouseArea {
                            id: mMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (mBtn.modelData.cmd === "back10") AndroidState.seekMediaBy(-10000)
                                else if (mBtn.modelData.cmd === "fwd10") AndroidState.seekMediaBy(10000)
                                else AndroidState.mediaAction(mBtn.modelData.cmd)
                            }
                        }
                    }
                }
            }
        }

        RowLayout {
            visible: root.hasTimeline
            Layout.fillWidth: true
            spacing: Math.round(6 * root.d)

            StyledText {
                text: root.formatTime(root.displayPos)
                color: ConnectStyle.subtext
                font.family: ConnectStyle.fontNumbers
                font.pixelSize: Math.max(9, Math.round(9.5 * root.d))
            }

            Item {
                id: seekTrack
                Layout.fillWidth: true
                implicitHeight: Math.round(14 * root.d)
                readonly property real ratio: AndroidState.mediaLength > 0
                    ? Math.max(0, Math.min(1, root.displayPos / AndroidState.mediaLength))
                    : 0

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: Math.round((seekMouse.containsMouse || root.draggingSeek ? 6 : 4) * root.d)
                    radius: ConnectStyle.pillRadius(height)
                    color: ConnectStyle.fillQuiet
                    Behavior on height { NumberAnimation { duration: ConnectStyle.feedbackDuration } }

                    Rectangle {
                        width: Math.round(parent.width * seekTrack.ratio)
                        height: parent.height
                        radius: parent.radius
                        color: ConnectStyle.accentFill
                    }
                }

                MouseArea {
                    id: seekMouse
                    anchors.fill: parent
                    enabled: AndroidState.mediaCanSeek && AndroidState.mediaLength > 0
                    hoverEnabled: true
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    function posFromX(mx: real): int {
                        const r = Math.max(0, Math.min(1, mx / Math.max(1, width)))
                        return Math.round(r * AndroidState.mediaLength)
                    }
                    onPressed: mouse => {
                        root.draggingSeek = true
                        root.displayPos = posFromX(mouse.x)
                    }
                    onPositionChanged: mouse => {
                        if (root.draggingSeek)
                            root.displayPos = posFromX(mouse.x)
                    }
                    onReleased: mouse => {
                        const target = posFromX(mouse.x)
                        root.draggingSeek = false
                        AndroidState.seekMedia(target)
                    }
                }
            }

            StyledText {
                text: root.formatTime(AndroidState.mediaLength)
                color: ConnectStyle.subtext
                font.family: ConnectStyle.fontNumbers
                font.pixelSize: Math.max(9, Math.round(9.5 * root.d))
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(6 * root.d)

            ConnectPlate {
                implicitWidth: Math.round(24 * root.d)
                implicitHeight: Math.round(24 * root.d)
                radius: ConnectStyle.compactRadius(12)
                color: muteMouse.containsMouse ? ConnectStyle.fillHover : ConnectStyle.fillQuiet

                MaterialSymbol {
                    anchors.centerIn: parent
                    readonly property int v: root.draggingVol ? root.dragVol : AndroidState.mediaVolume
                    text: v === 0 ? "volume_off" : (v > 0 && v < 50 ? "volume_down" : "volume_up")
                    iconSize: Math.round(14 * root.d)
                    color: v === 0 ? ConnectStyle.danger : ConnectStyle.text
                }

                MouseArea {
                    id: muteMouse
                    anchors.fill: parent
                    enabled: AndroidState.connected
                    hoverEnabled: true
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: AndroidState.toggleMediaMute()
                }
            }

            Item {
                id: volTrack
                Layout.fillWidth: true
                implicitHeight: Math.round(18 * root.d)
                readonly property int shownVol: root.draggingVol ? root.dragVol : Math.max(0, AndroidState.mediaVolume)
                readonly property real ratio: root.hasVolume ? Math.max(0, Math.min(1, volTrack.shownVol / 100)) : 0

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: Math.round((volMouse.containsMouse || root.draggingVol ? 6 : 4) * root.d)
                    radius: ConnectStyle.pillRadius(height)
                    color: ConnectStyle.fillQuiet
                    Behavior on height { NumberAnimation { duration: ConnectStyle.feedbackDuration } }

                    Rectangle {
                        width: Math.round(parent.width * volTrack.ratio)
                        height: parent.height
                        radius: parent.radius
                        color: ConnectStyle.accentFill
                    }
                }

                MouseArea {
                    id: volMouse
                    anchors.fill: parent
                    enabled: AndroidState.connected
                    hoverEnabled: true
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    function volFromX(mx: real): int {
                        return Math.round(Math.max(0, Math.min(1, mx / Math.max(1, width))) * 100)
                    }
                    onPressed: mouse => {
                        root.draggingVol = true
                        root.dragVol = volFromX(mouse.x)
                    }
                    onPositionChanged: mouse => {
                        if (root.draggingVol)
                            root.dragVol = volFromX(mouse.x)
                    }
                    onReleased: mouse => {
                        const target = volFromX(mouse.x)
                        root.draggingVol = false
                        AndroidState.setMediaVolume(target)
                    }
                }
            }

            StyledText {
                Layout.preferredWidth: Math.round(28 * root.d)
                horizontalAlignment: Text.AlignRight
                text: root.hasVolume || root.draggingVol ? `${volTrack.shownVol}%` : "—"
                color: ConnectStyle.subtext
                font.family: ConnectStyle.fontNumbers
                font.pixelSize: Math.max(9, Math.round(9.5 * root.d))
                font.weight: ConnectStyle.weight(Font.DemiBold)
            }

            ConnectPlate {
                implicitWidth: audioRow.implicitWidth + Math.round(12 * root.d)
                implicitHeight: Math.round(24 * root.d)
                radius: ConnectStyle.compactRadius(12)
                lit: AndroidState.audioEnabled
                color: AndroidState.audioEnabled
                    ? ConnectStyle.accentFill
                    : (audioMouse.containsMouse ? ConnectStyle.fillHover : ConnectStyle.fillQuiet)
                Behavior on color { ColorAnimation { duration: ConnectStyle.feedbackDuration } }

                Row {
                    id: audioRow
                    anchors.centerIn: parent
                    spacing: Math.round(4 * root.d)

                    MaterialSymbol {
                        anchors.verticalCenter: parent.verticalCenter
                        text: AndroidState.audioEnabled ? "headphones" : "headset_off"
                        iconSize: Math.round(13 * root.d)
                        fill: AndroidState.audioEnabled ? 1 : 0
                        color: AndroidState.audioEnabled ? ConnectStyle.inkOnAccentFill : ConnectStyle.subtext
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Translation.tr("Mirror audio")
                        color: AndroidState.audioEnabled ? ConnectStyle.inkOnAccentFill : ConnectStyle.subtext
                        font.family: ConnectStyle.fontMain
                        font.pixelSize: Math.max(9, Math.round(9.5 * root.d))
                        font.weight: ConnectStyle.weight(AndroidState.audioEnabled ? Font.Bold : Font.Medium)
                    }
                }

                MouseArea {
                    id: audioMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: AndroidState.audioEnabled = !AndroidState.audioEnabled
                }
            }
        }
    }
}
