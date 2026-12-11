pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.arawato.style

Item {
    id: root
    anchors.fill: parent

    readonly property var wCfg: ArawatoStyle.cfg?.widgets
    readonly property bool widgetsEnabled: (wCfg?.enabled ?? true) && !GlobalStates.screenLocked
    readonly property bool isGrouped: wCfg?.grouped ?? false
    readonly property bool showClock: wCfg?.showClock ?? true
    readonly property bool showWeather: wCfg?.showWeather ?? true
    readonly property bool showMedia: wCfg?.showMedia ?? true
    readonly property bool showVisualizer: wCfg?.showVisualizer ?? true
    readonly property bool vinylSpin: wCfg?.vinylSpin ?? true

    readonly property bool hasAnyWidget: widgetsEnabled && (showClock || showWeather || showMedia)
    readonly property int barSafeTop: ArawatoStyle.barHeight + ArawatoStyle.barMargin * 2 + 12
    readonly property int barSafeBottom: ArawatoStyle.barHeight + ArawatoStyle.barMargin * 2 + 12
    readonly property int screenW: width > 0 ? width : 1366
    readonly property int screenH: height > 0 ? height : 768

    visible: hasAnyWidget

    readonly property date now: DateTime.clock.date
    readonly property var player: MprisController.activePlayer
    readonly property bool isPlaying: player ? (player.isPlaying ?? false) : false
    readonly property string trackTitle: MprisController.titleOf(player) || "NO ACTIVE TRACK"
    readonly property string trackArtist: MprisController.artistOf(player) || "IDLE"
    readonly property string trackArt: MprisController.artUrlOf(player)
    readonly property real trackPos: MprisController.positionOf(player)
    readonly property real trackLen: MprisController.lengthOf(player)
    readonly property real trackRatio: trackLen > 0 ? Math.max(0, Math.min(1, trackPos / trackLen)) : 0

    readonly property string tempStr: { const t = (Weather.data ?? ({})).temp ?? (Weather.data ?? ({})).temperature ?? (Weather.data ?? ({})).currentTemp ?? ""; return String(t).length > 0 ? String(t) : "--°" }
    readonly property string cityStr: { const c = Weather.visibleCity || Weather.configCity || ""; return c.length > 0 ? c.toUpperCase() : "LOCAL" }
    readonly property string humStr: String(Weather.data?.humidity ?? "--")
    readonly property string windStr: String(Weather.data?.wind ?? Weather.data?.windSpeed ?? "--")
    readonly property string skyStr: String(Weather.data?.condition ?? Weather.data?.description ?? Weather.data?.weatherDesc ?? (Weather.enabled ? "SYNCING" : "DISABLED")).toUpperCase()

    readonly property bool visualizerActive: visible && showMedia && showVisualizer && isPlaying && !ArawatoStyle.lowPower && !GameMode.active
    property var cavaBars: [12, 24, 18, 42, 65, 48, 30, 74, 88, 52, 34, 60, 82, 45, 28, 56, 70, 38, 22, 46, 32, 18, 26, 14]

    Process {
        id: cavaProc
        running: root.visualizerActive
        command: ["bash", "-c", "command -v cava >/dev/null 2>&1 && printf '[general]
framerate=24
bars=24
[output]
method=raw
raw_target=/dev/stdout
data_format=ascii
ascii_max_range=100 ' | cava -p /dev/stdin"]
        stdout: SplitParser {
            onRead: line => {
                const parts = line.trim().split(";").filter(s => s.length > 0)
                if (parts.length >= 12) root.cavaBars = parts.slice(0, 24).map(v => Math.max(6, Math.min(100, parseInt(v, 10) || 6)))
            }
        }
    }

    function fmtDuration(sec: real): string {
        const s = Math.max(0, Math.floor(Number.isFinite(sec) ? sec : 0))
        return String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0")
    }

    function progressLine(ratio: real, len: int): string {
        const r = Math.max(0, Math.min(1, Number.isFinite(ratio) ? ratio : 0))
        const pos = Math.round(r * Math.max(1, len - 1))
        let out = ""
        for (let i = 0; i < len; i++) out += (i === pos ? "o" : (i < pos ? "=" : "-"))
        return "[" + out + "]"
    }

    function snapPosition(selfItem: Item, rawX: real, rawY: real, w: real, h: real): var {
        const snapDist = 14, gap = 8, minX = 8
        const maxX = Math.max(minX, root.screenW - w - 8)
        const minY = root.barSafeTop
        const maxY = Math.max(minY, root.screenH - h - root.barSafeBottom)
        let nx = Math.max(minX, Math.min(maxX, rawX))
        let ny = Math.max(minY, Math.min(maxY, rawY))
        if (Math.abs(nx - minX) <= snapDist) nx = minX
        if (Math.abs(nx - maxX) <= snapDist) nx = maxX
        if (Math.abs(ny - minY) <= snapDist) ny = minY
        if (Math.abs(ny - maxY) <= snapDist) ny = maxY
        const peers = [clockCard, weatherCard, mediaCard]
        for (let i = 0; i < peers.length; i++) {
            const p = peers[i]
            if (!p || p === selfItem || !p.visible) continue
            if (Math.abs(nx - p.x) <= snapDist) nx = p.x
            if (Math.abs((nx + w) - (p.x + p.width)) <= snapDist) nx = p.x + p.width - w
            if (Math.abs(nx - (p.x + p.width + gap)) <= snapDist) nx = p.x + p.width + gap
            if (Math.abs((nx + w + gap) - p.x) <= snapDist) nx = p.x - w - gap
            if (Math.abs(ny - p.y) <= snapDist) ny = p.y
            if (Math.abs((ny + h) - (p.y + p.height)) <= snapDist) ny = p.y + p.height - h
            if (Math.abs(ny - (p.y + p.height + gap)) <= snapDist) ny = p.y + p.height + gap
            if (Math.abs((ny + h + gap) - p.y) <= snapDist) ny = p.y - h - gap
        }
        return { x: Math.round(Math.max(minX, Math.min(maxX, nx))), y: Math.round(Math.max(minY, Math.min(maxY, ny))) }
    }

    FreeWidgetCard {
        id: clockCard
        boundsHost: root
        visible: !root.isGrouped && root.showClock
        headerTitle: "HOUR & DATE"
        cfgPrefix: "clock"
        showKey: "showClock"
        defaultW: 230
        defaultX: Math.max(16, root.screenW - 486)
        defaultY: root.barSafeTop

        Text { Layout.fillWidth: true; text: Qt.formatTime(root.now, ArawatoStyle.lowPower ? "HH:mm" : "HH:mm:ss"); color: ArawatoStyle.bone; font.family: ArawatoStyle.fontDisplay; font.pixelSize: Math.round((clockCard.width < 215 ? 32 : 38) * ArawatoStyle.fontScale); font.letterSpacing: 2 }
        Text { Layout.fillWidth: true; text: Qt.formatDate(root.now, "ddd dd MMM yyyy").toUpperCase(); color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true }
        Text { Layout.fillWidth: true; text: Translation.tr("TZ") + ": " + Qt.formatDateTime(root.now, "t"); color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1) }
    }

    FreeWidgetCard {
        id: weatherCard
        boundsHost: root
        visible: !root.isGrouped && root.showWeather
        headerTitle: "WEATHER"
        cfgPrefix: "weather"
        showKey: "showWeather"
        defaultW: 230
        defaultX: Math.max(16, root.screenW - 248)
        defaultY: root.barSafeTop

        Text { Layout.fillWidth: true; text: "[*] " + root.tempStr + " / " + root.cityStr; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textUi; font.bold: true; elide: Text.ElideRight }
        Text { Layout.fillWidth: true; text: Translation.tr("Humidity") + ": " + root.humStr + " | " + Translation.tr("Wind") + ": " + root.windStr; color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1); elide: Text.ElideRight }
        Text { Layout.fillWidth: true; text: Translation.tr("Sky") + ": " + root.skyStr; color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1); elide: Text.ElideRight }
    }

    FreeWidgetCard {
        id: mediaCard
        boundsHost: root
        visible: !root.isGrouped && root.showMedia
        headerTitle: "MEDIA PLAYER"
        cfgPrefix: "media"
        showKey: "showMedia"
        defaultW: 468
        minW: 260
        defaultX: Math.max(16, root.screenW - 486)
        defaultY: root.barSafeTop + 132

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Rectangle {
                readonly property int boxSize: mediaCard.width < 320 ? 64 : 80
                Layout.preferredWidth: boxSize; Layout.preferredHeight: boxSize; Layout.alignment: Qt.AlignVCenter
                color: ArawatoStyle.carbon; border.width: 1; border.color: root.isPlaying ? ArawatoStyle.crimson : ArawatoStyle.dim

                Item {
                    id: freeVinyl
                    anchors.centerIn: parent; width: parent.width - 10; height: parent.height - 10
                    RotationAnimator on rotation { from: freeVinyl.rotation; to: freeVinyl.rotation + 360; duration: 9000; loops: Animation.Infinite; running: mediaCard.visible && root.isPlaying && root.vinylSpin && ArawatoStyle.animationsEnabled && !GameMode.active }
                    Rectangle {
                        anchors.fill: parent; radius: width / 2; color: ArawatoStyle.graphite; border.width: 2; border.color: ArawatoStyle.dim; clip: true
                        Image { anchors.fill: parent; anchors.margins: 3; source: root.trackArt; fillMode: Image.PreserveAspectCrop; sourceSize.width: 150; sourceSize.height: 150; asynchronous: true; visible: root.trackArt.length > 0 && status === Image.Ready }
                        Rectangle { anchors.centerIn: parent; width: Math.round(parent.width * 0.34); height: width; radius: width / 2; color: ArawatoStyle.crimson; border.width: 1; border.color: ArawatoStyle.carbon }
                        Rectangle { anchors.centerIn: parent; width: 6; height: 6; radius: 3; color: ArawatoStyle.carbon }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true; spacing: 4
                Text { Layout.fillWidth: true; text: Translation.tr("ARTIST") + ": " + root.trackArtist; color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1); elide: Text.ElideRight }
                Item {
                    id: wTrackMarquee
                    readonly property int gap: 28
                    readonly property bool overflow: wTrackTxt1.implicitWidth > width
                    property real offset: 0
                    Layout.fillWidth: true; implicitHeight: wTrackTxt1.implicitHeight; clip: true
                    Connections { target: root; function onTrackTitleChanged() { wTrackMarquee.offset = 0 } }
                    Timer { interval: 32; repeat: true; running: mediaCard.visible && root.isPlaying && wTrackMarquee.overflow && ArawatoStyle.animationsEnabled && !ArawatoStyle.lowPower; onTriggered: wTrackMarquee.offset = (wTrackMarquee.offset + 1.2) % (wTrackTxt1.implicitWidth + wTrackMarquee.gap) }
                    Text { id: wTrackTxt1; x: wTrackMarquee.overflow ? -wTrackMarquee.offset : 0; text: root.trackTitle; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true }
                    Text { visible: wTrackMarquee.overflow; x: wTrackTxt1.x + wTrackTxt1.implicitWidth + wTrackMarquee.gap; text: root.trackTitle; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true }
                }
                RowLayout {
                    Layout.fillWidth: true; spacing: 6
                    Text { Layout.fillWidth: true; text: root.fmtDuration(root.trackPos) + " / " + root.fmtDuration(root.trackLen); color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1) }
                    Text { text: "[◀◀]"; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1); MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player) root.player.previous() } }
                    Text { text: root.isPlaying ? "[❚❚]" : "[▶]"; color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1); font.bold: true; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player) root.player.togglePlaying() } }
                    Text { text: "[▶▶]"; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1); MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player) root.player.next() } }
                }
                Text { Layout.fillWidth: true; text: root.progressLine(root.trackRatio, Math.max(12, Math.floor((mediaCard.width - 130) / 8))); color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1); elide: Text.ElideRight }
                Rectangle {
                    visible: root.showVisualizer; Layout.fillWidth: true; implicitHeight: 22; color: ArawatoStyle.carbon; border.width: 1; border.color: ArawatoStyle.dim
                    Row {
                        anchors.fill: parent; anchors.margins: 3; spacing: 2
                        Repeater {
                            model: root.cavaBars
                            delegate: Rectangle {
                                required property var modelData
                                readonly property real level: root.isPlaying ? (Number(modelData) / 100.0) : 0.12
                                width: Math.max(2, (parent.width - 46) / 24); height: Math.max(2, Math.round(parent.height * level)); anchors.bottom: parent.bottom; color: root.isPlaying ? ArawatoStyle.crimson : ArawatoStyle.dim
                            }
                        }
                    }
                }
            }
        }
    }

    GroupedWidgetsHud {
        boundsHost: root
        visible: root.isGrouped
        now: root.now
        player: root.player
        isPlaying: root.isPlaying
        trackTitle: root.trackTitle
        trackArtist: root.trackArtist
        tempStr: root.tempStr
        cityStr: root.cityStr
        skyStr: root.skyStr
        showClock: root.showClock
        showWeather: root.showWeather
        showMedia: root.showMedia
    }
}
