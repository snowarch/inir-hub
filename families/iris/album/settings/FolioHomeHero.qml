pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Widgets
import qs
import qs.services
import qs.modules.common
import qs.modules.iris.components
import qs.modules.iris.style
import qs.modules.iris.prism.core
import qs.modules.iris.prism.model
import qs.modules.iris.prism.fx
import qs.modules.iris.prism.controls

// Home is the person's: their desktop as it stands beside what they change every day. The picture fills its card to the
// day's height and is Appearance's card (a press opens it); at its foot its name and how it is set, with the wallpaper
// and the next one a press away. The day's side holds its keys, then the two levels people reach for
// most, so neither side stands half empty (his 11-19: "distribuí mejor el wallpaper"). A machine without a sound server
// or a dimmable screen simply shows no level: nothing here says what is missing.
Item {
    id: root
    signal reach(var row)
    signal opened(string chapter, Item cover)
    // The picture is Appearance's own card while the sidebar lists it; taken off there, it is the wallpaper's as before.
    readonly property bool leads: PrismModel.navOrder.includes("look")
    property alias desk: desk
    function openDesk(): void {
        if (root.leads) root.opened("look", desk)
        else PrismState.go("wallpaper")
    }

    readonly property real gap: PrismTheme.dp(14)
    readonly property real pad: PrismTheme.dp(18)
    readonly property bool stacked: root.width < PrismTheme.dp(720)
    readonly property real deskWidth: root.stacked ? root.width : Math.round((root.width - root.gap) * 0.47)
    readonly property real dayWidth: root.stacked ? root.width : root.width - root.deskWidth - root.gap
    readonly property real dayHeight: tiles.implicitHeight + (root.levels ? PrismTheme.dp(8) + bench.height : 0)
    readonly property real topHeight: root.stacked ? 0 : Math.max(PrismTheme.dp(220), root.dayHeight)
    // The screen Settings stands on, or the first one: its brightness is the one people mean.
    readonly property var monitor: Brightness.monitors.find(entry => entry.screen?.name === NiriService.currentOutput) ?? Brightness.monitors[0] ?? null
    // A screen that answers with a level (a nested or virtual output reads "ready" with none).
    readonly property bool dims: Boolean(root.monitor?.ready) && Number.isFinite(Number(root.monitor?.brightness))
    readonly property bool levels: Audio.ready || root.dims
    implicitHeight: root.stacked ? desk.height + root.gap + day.height : root.topHeight

    // The desktop.
    ClippingRectangle {
        id: desk
        width: root.deskWidth
        // Stacked (the side column open), a band, not a poster: the day's keys stay in view under it.
        height: root.stacked ? Math.round(root.width * 0.36) : root.topHeight
        radius: PrismTheme.cardRadius
        color: PrismTheme.night
        // Under the picture, and in its place while there is none: the desktop's own colours as art, never a black hole.
        PrismFlow {
            anchors.fill: parent
            tint: "blue"
            seed: 0.41
            centre: Qt.point(0.5, 0.45)
            thickness: 0.6
        }
        PrismEditorialImage {
            id: picture
            anchors.fill: parent
            wallpaperPath: String(Wallpapers.effectiveWallpaperPath ?? "")
            decodeWidth: Math.round(desk.width * 2)
            tracker: desk
        }
        // The foot darkens just enough for white words, whatever the picture.
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: Math.max(PrismTheme.dp(88), Math.round(parent.height * 0.5))
            gradient: Gradient {
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 0.68; color: PrismTheme.spot }
                GradientStop { position: 1; color: PrismTheme.spot }
            }
        }
        MouseArea {
            id: deskArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            activeFocusOnTab: true
            Accessible.role: Accessible.Link
            Accessible.name: called.text
            Accessible.onPressAction: root.openDesk()
            Keys.onReturnPressed: root.openDesk()
            Keys.onEnterPressed: root.openDesk()
            Keys.onSpacePressed: root.openDesk()
            onClicked: root.openDesk()
        }
        Rectangle {
            anchors.fill: parent
            visible: deskArea.activeFocus
            radius: desk.radius
            color: "transparent"
            border.width: PrismTheme.dp(2)
            border.color: PrismTheme.glow
        }
        // The section's name and how it is set; or the picture's (a file's own name only when a person would say it).
        Column {
            x: root.pad
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.pad
            width: parent.width - 2 * root.pad - keys.width - PrismTheme.dp(12)
            spacing: PrismTheme.dp(2)
            PrismText {
                id: called
                width: parent.width
                readonly property string path: String(Wallpapers.effectiveWallpaperPath ?? "")
                text: root.leads ? Translation.tr("Appearance") : path.length > 0 ? PrismModel.wallpaperName(path) : Translation.tr("Choose a wallpaper")
                color: PrismTheme.paper
                font.pixelSize: root.leads ? PrismTheme.title : PrismTheme.row
                font.weight: root.leads ? Font.Bold : Font.DemiBold
                font.letterSpacing: -(root.leads ? PrismTheme.title : PrismTheme.row) * 0.015
                elide: Text.ElideRight
            }
            PrismText {
                width: parent.width
                visible: root.leads
                text: PrismModel.chapterSays("look")
                color: PrismTheme.spotInk2
                font.pixelSize: PrismTheme.small
            }
        }
        // The wallpaper stays one press away, and so does the next one.
        Row {
            id: keys
            anchors.right: parent.right
            anchors.rightMargin: PrismTheme.dp(14)
            anchors.bottom: parent.bottom
            anchors.bottomMargin: PrismTheme.dp(14)
            spacing: PrismTheme.dp(6)
            PrismRound {
                visible: root.leads
                overArt: true
                smoked: true
                implicitWidth: PrismTheme.dp(34)
                glyph: "wallpaper"
                Accessible.name: Translation.tr("Wallpaper")
                onClicked: PrismState.go("wallpaper")
            }
            PrismRound {
                overArt: true
                smoked: true
                implicitWidth: PrismTheme.dp(34)
                glyph: "shuffle"
                Accessible.name: Translation.tr("Next wallpaper")
                onClicked: Wallpapers.nextWallpaper(Appearance.m3colors.darkmode, NiriService.currentOutput)
            }
        }
    }

    // Every day: its keys, then sound and light, each level moving the real thing.
    Rectangle {
        id: day
        x: root.stacked ? 0 : root.deskWidth + root.gap
        y: root.stacked ? desk.height + root.gap : 0
        width: root.dayWidth
        height: root.stacked ? root.dayHeight : root.topHeight
        // Beside the picture, on the page itself: each tile is a card of its own, nothing boxes them again.
        color: "transparent"
        FolioHome {
            id: tiles
            width: parent.width
            fillRows: root.levels ? 0 : 2
            onReach: row => root.reach(row)
        }
        FolioSlab {
            id: bench
            visible: root.levels
            // Side by side, the levels sit at the foot, level with the picture's.
            y: parent.height - height
            width: parent.width
            height: levels.implicitHeight + PrismTheme.dp(24)
            radius: PrismTheme.rowRadius
        }
        Column {
            id: levels
            visible: root.levels
            x: PrismTheme.dp(12)
            y: bench.y + PrismTheme.dp(12)
            width: parent.width - 2 * x
            spacing: PrismTheme.dp(10)
            Row {
                visible: Audio.ready
                width: parent.width
                spacing: PrismTheme.dp(10)
                PrismRound {
                    id: mute
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: PrismTheme.dp(30)
                    ghost: !Boolean(Audio.sink?.audio?.muted)
                    lit: Boolean(Audio.sink?.audio?.muted)
                    glyph: Audio.sink?.audio?.muted ? "volume_off" : "volume_up"
                    glyphSize: PrismTheme.dp(16)
                    Accessible.name: Translation.tr("Mute")
                    onClicked: Audio.toggleMute()
                }
                PrismSlider {
                    id: volume
                    width: parent.width - mute.width - parent.spacing
                    anchors.verticalCenter: parent.verticalCenter
                    label: Math.round(volume.live) + "%"
                    Accessible.name: Translation.tr("Volume")
                    from: 0
                    to: 100
                    value: Math.round(Audio.value * 100)
                    onMoved: value => { Audio.lastUserChange = Date.now(); if (Audio.sink?.audio) Audio.sink.audio.volume = value / 100 }
                    onCommitted: value => { Audio.lastUserChange = Date.now(); if (Audio.sink?.audio) Audio.sink.audio.volume = value / 100 }
                }
            }
            Row {
                visible: root.dims
                width: parent.width
                spacing: PrismTheme.dp(10)
                Item {
                    width: PrismTheme.dp(30)
                    height: width
                    anchors.verticalCenter: parent.verticalCenter
                    PrismGlyph {
                        anchors.centerIn: parent
                        text: "light_mode"
                        iconSize: PrismTheme.dp(16)
                        filled: true
                        color: IrisTone.spark
                    }
                }
                PrismSlider {
                    id: light
                    width: parent.width - PrismTheme.dp(30) - parent.spacing
                    anchors.verticalCenter: parent.verticalCenter
                    label: Math.round(light.live) + "%"
                    Accessible.name: Translation.tr("Brightness")
                    from: 1
                    to: 100
                    value: Math.round(Number(root.monitor?.brightness ?? 0) * 100)
                    onMoved: value => root.monitor?.setBrightness(value / 100)
                    onCommitted: value => root.monitor?.setBrightness(value / 100)
                }
            }
        }
    }
}
