pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import "../../state"

// ANSi media pane modeled after ANSi's native MediaPane: bold track, accent artist,
// character-cell seek bar, << || >> controls, character-cell volume slider, and [x] mirror audio.
AnsiFrame {
    id: root

    readonly property bool hasTrack: AndroidState.mediaTitle.length > 0
    readonly property bool hasTimeline: AndroidState.mediaLength > 0
    readonly property bool hasVolume: AndroidState.mediaVolume >= 0
    readonly property bool multiPlayer: (AndroidState.mediaPlayers ?? []).length > 1

    property int displayPos: AndroidState.mediaPosition
    property bool draggingSeek: false
    property bool draggingVol: false
    property int dragVol: Math.max(0, AndroidState.mediaVolume)

    title: Translation.tr("Media")
    status: AndroidState.mediaPlayer.length > 0 ? AndroidState.mediaPlayer : (AndroidState.mediaPlaying ? "playing" : "")
    focused: AndroidState.mediaPlaying
    padX: 10
    padY: 4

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
            if (!root.draggingSeek) root.displayPos = AndroidState.mediaPosition
        }
        function onMediaPlayingChanged(): void {
            if (!root.draggingSeek) root.displayPos = AndroidState.mediaPosition
        }
        function onMediaPositionChanged(): void {
            if (!root.draggingSeek) root.displayPos = AndroidState.mediaPosition
        }
        function onMediaVolumeChanged(): void {
            if (!root.draggingVol && AndroidState.mediaVolume >= 0) root.dragVol = AndroidState.mediaVolume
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

    ColumnLayout {
        width: parent.width
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Image {
                id: coverImg
                visible: status === Image.Ready
                Layout.preferredWidth: Math.round(42 * ConnectStyle.density)
                Layout.preferredHeight: Math.round(42 * ConnectStyle.density)
                source: AndroidState.mediaArtUrl
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(48, 48)
                asynchronous: true
                smooth: false
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: root.hasTrack
                        ? AndroidState.mediaTitle
                        : ConnectStyle.say(AndroidState.connected ? Translation.tr("No media playing") : Translation.tr("Connect phone for media controls"))
                    textFormat: Text.PlainText
                    color: root.hasTrack ? ConnectStyle.text : ConnectStyle.muted
                    font.family: ConnectStyle.fontMono
                    font.pixelSize: ConnectStyle.typeMeta
                    font.weight: root.hasTrack ? Font.Bold : Font.Normal
                    renderType: Text.NativeRendering
                }

                Text {
                    Layout.fillWidth: true
                    visible: text.length > 0
                    elide: Text.ElideRight
                    text: {
                        if (AndroidState.mediaArtist.length > 0) {
                            return AndroidState.mediaAlbum.length > 0
                                ? `${AndroidState.mediaArtist} · ${AndroidState.mediaAlbum}`
                                : AndroidState.mediaArtist
                        }
                        return ""
                    }
                    textFormat: Text.PlainText
                    color: ConnectStyle.accent
                    font.family: ConnectStyle.fontMono
                    font.pixelSize: ConnectStyle.typeCaption
                    renderType: Text.NativeRendering
                }
            }

            AnsiButton {
                visible: root.multiPlayer
                label: "src"
                accessibleName: Translation.tr("Switch")
                onClicked: AndroidState.cycleMediaPlayer()
            }
        }

        // Timeline gauge
        AnsiGauge {
            visible: root.hasTimeline
            Layout.fillWidth: true
            interactive: AndroidState.mediaCanSeek && AndroidState.mediaLength > 0
            value: AndroidState.mediaLength > 0 ? root.displayPos / AndroidState.mediaLength : 0
            onDragging: ratio => {
                root.draggingSeek = true
                root.displayPos = Math.round(ratio * AndroidState.mediaLength)
            }
            onSeeked: ratio => {
                const target = Math.round(ratio * AndroidState.mediaLength)
                root.draggingSeek = false
                AndroidState.seekMedia(target)
            }
        }

        // Timestamps + terminal transport controls (<< || >>)
        Item {
            Layout.fillWidth: true
            implicitHeight: Math.max(20, Math.round(ConnectStyle.typeCaption * 1.6))

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                visible: root.hasTimeline
                text: root.formatTime(root.displayPos)
                textFormat: Text.PlainText
                color: ConnectStyle.muted
                font.family: ConnectStyle.fontMono
                font.pixelSize: ConnectStyle.typeCaption
                renderType: Text.NativeRendering
            }

            Row {
                anchors.centerIn: parent
                spacing: 4

                AnsiButton {
                    visible: AndroidState.mediaCanSeek && root.hasTimeline
                    plain: true
                    raw: true
                    label: "-10"
                    onClicked: AndroidState.seekMediaBy(-10000)
                }

                AnsiButton {
                    plain: true
                    raw: true
                    label: "<<"
                    onClicked: AndroidState.mediaAction("prev")
                }

                AnsiButton {
                    plain: true
                    raw: true
                    label: AndroidState.mediaPlaying ? "||" : "|>"
                    on: AndroidState.mediaPlaying
                    onClicked: AndroidState.mediaAction("playpause")
                }

                AnsiButton {
                    plain: true
                    raw: true
                    label: ">>"
                    onClicked: AndroidState.mediaAction("next")
                }

                AnsiButton {
                    visible: AndroidState.mediaCanSeek && root.hasTimeline
                    plain: true
                    raw: true
                    label: "+10"
                    onClicked: AndroidState.seekMediaBy(10000)
                }
            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: root.hasTimeline
                text: root.formatTime(AndroidState.mediaLength)
                textFormat: Text.PlainText
                color: ConnectStyle.muted
                font.family: ConnectStyle.fontMono
                font.pixelSize: ConnectStyle.typeCaption
                renderType: Text.NativeRendering
            }
        }

        // Volume slider + mute + mirror audio toggle
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            readonly property int shownVol: root.draggingVol ? root.dragVol : Math.max(0, AndroidState.mediaVolume)

            AnsiButton {
                plain: true
                label: parent.shownVol === 0 ? "mute" : "vol"
                danger: parent.shownVol === 0 && root.hasVolume
                enabled: AndroidState.connected
                onClicked: AndroidState.toggleMediaMute()
            }

            AnsiGauge {
                Layout.fillWidth: true
                interactive: AndroidState.connected
                value: root.hasVolume || root.draggingVol ? parent.shownVol / 100.0 : 0
                fillColor: parent.shownVol === 0 ? ConnectStyle.muted : ConnectStyle.accent
                onDragging: ratio => {
                    root.draggingVol = true
                    root.dragVol = Math.round(ratio * 100)
                }
                onSeeked: ratio => {
                    const target = Math.round(ratio * 100)
                    root.draggingVol = false
                    AndroidState.setMediaVolume(target)
                }
            }

            Text {
                Layout.preferredWidth: Math.round(30 * ConnectStyle.density)
                horizontalAlignment: Text.AlignRight
                text: root.hasVolume || root.draggingVol ? `${parent.shownVol}%` : "--"
                textFormat: Text.PlainText
                color: ConnectStyle.subtext
                font.family: ConnectStyle.fontMono
                font.pixelSize: ConnectStyle.typeCaption
                renderType: Text.NativeRendering
            }

            AnsiButton {
                checkable: true
                on: AndroidState.audioEnabled
                label: Translation.tr("Mirror audio")
                onClicked: AndroidState.audioEnabled = !AndroidState.audioEnabled
            }
        }
    }
}
