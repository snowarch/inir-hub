pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.arawato.style

Rectangle {
    id: groupedHud
    required property Item boundsHost
    property string screenName: ""
    required property date now
    required property var player
    required property bool isPlaying
    required property string trackTitle
    required property string trackArtist
    property string trackArt: ""
    property real trackPos: 0
    property real trackLen: 0
    property real trackRatio: 0
    property var cavaBars: [12, 24, 18, 42, 65, 48, 30, 74, 88, 52, 34, 60, 82, 45, 28, 56, 70, 38, 22, 46, 32, 18, 26, 14]
    property bool showVisualizer: true
    property bool vinylSpin: true
    required property string tempStr
    required property string cityStr
    property string humStr: "--"
    property string windStr: "--"
    required property string skyStr
    required property bool showClock
    required property bool showWeather
    required property bool showMedia

    property bool dragging: false
    property bool resizing: false
    property real _dragX: 0
    property real _dragY: 0
    property real _resizeW: 476
    property real _resizeH: 260

    readonly property var wCfg: ArawatoStyle.cfg?.widgets
    readonly property var screenRec: ArawatoConfig.getWidgetLayout(groupedHud.screenName, "grouped")
    readonly property int barSafeTop: ArawatoStyle.barHeight + ArawatoStyle.barMargin * 2 + 12
    readonly property int barSafeBottom: ArawatoStyle.barHeight + ArawatoStyle.barMargin * 2 + 12
    readonly property int screenW: boundsHost.width > 0 ? boundsHost.width : 1366
    readonly property int screenH: boundsHost.height > 0 ? boundsHost.height : 768

    readonly property int savedX: {
        void ArawatoConfig.revision
        if (screenRec && screenRec.x !== undefined && Number(screenRec.x) >= 0) return Math.round(Number(screenRec.x))
        return Number(wCfg?.x ?? -1)
    }
    readonly property int savedY: {
        void ArawatoConfig.revision
        if (screenRec && screenRec.y !== undefined && Number(screenRec.y) >= 0) return Math.round(Number(screenRec.y))
        return Number(wCfg?.y ?? -1)
    }
    readonly property int cfgW: {
        void ArawatoConfig.revision
        const raw = (screenRec && screenRec.w !== undefined && Number(screenRec.w) > 0) ? Number(screenRec.w) : Number(wCfg?.width ?? 476)
        return Math.max(320, Math.min(860, raw))
    }
    readonly property int cfgH: {
        void ArawatoConfig.revision
        if (screenRec && screenRec.h !== undefined && Number(screenRec.h) >= 0) return Math.round(Number(screenRec.h))
        return Number(wCfg?.height ?? 0)
    }
    readonly property int autoH: gCol.implicitHeight + 16
    readonly property bool compactCols: width < 410

    readonly property real resolvedW: cfgW
    readonly property real resolvedH: cfgH > 0 ? Math.max(autoH, Math.min(720, cfgH)) : autoH
    readonly property real resolvedX: Math.max(8, Math.min(Math.max(8, screenW - resolvedW - 8), savedX >= 0 ? savedX : Math.max(16, screenW - resolvedW - 18)))
    readonly property real resolvedY: Math.max(barSafeTop, Math.min(Math.max(barSafeTop, screenH - resolvedH - barSafeBottom), savedY >= 0 ? savedY : barSafeTop))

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

    width: resizing ? _resizeW : resolvedW
    height: resizing ? _resizeH : resolvedH
    x: dragging ? _dragX : resolvedX
    y: dragging ? _dragY : resolvedY

    color: ArawatoStyle.carbonSurface
    border.width: GlobalStates.widgetEditMode ? Math.max(2, ArawatoStyle.borderWidth) : ArawatoStyle.borderWidth
    border.color: (dragging || resizing || GlobalStates.widgetEditMode || gHover.hovered) ? ArawatoStyle.crimson : ArawatoStyle.dim

    Rectangle {
        visible: ArawatoStyle.glowEnabled && (groupedHud.dragging || groupedHud.resizing || gHover.hovered)
        anchors.fill: parent
        anchors.margins: -2
        color: "transparent"
        border.width: 2
        border.color: ArawatoStyle.neonGlow
    }

    HoverHandler { id: gHover }

    ColumnLayout {
        id: gCol
        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 8; spacing: 8

        RowLayout {
            Layout.fillWidth: true; spacing: 4
            Rectangle {
                Layout.fillWidth: true; implicitHeight: 20
                color: gDragMa.containsMouse || groupedHud.dragging ? ArawatoStyle.graphiteHover : ArawatoStyle.carbon
                border.width: 1; border.color: (gDragMa.containsMouse || groupedHud.dragging || GlobalStates.widgetEditMode) ? ArawatoStyle.crimson : ArawatoStyle.dim
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 6; spacing: 4
                    Text { text: "✥"; color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1) }
                    Text { Layout.fillWidth: true; text: Translation.tr("WIDGETS HUD"); color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1); font.bold: true; elide: Text.ElideRight }
                }
                MouseArea {
                    id: gDragMa; anchors.fill: parent; hoverEnabled: true; cursorShape: groupedHud.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    property real sx: 0; property real sy: 0; property real wx: 0; property real wy: 0
                    onPressed: mouse => {
                        const p = mapToItem(groupedHud.boundsHost, mouse.x, mouse.y)
                        sx = p.x; sy = p.y; wx = groupedHud.x; wy = groupedHud.y
                        groupedHud._dragX = wx; groupedHud._dragY = wy
                        groupedHud.dragging = true
                    }
                    onPositionChanged: mouse => {
                        if (!groupedHud.dragging) return
                        const p = mapToItem(groupedHud.boundsHost, mouse.x, mouse.y)
                        groupedHud._dragX = Math.max(8, Math.min(groupedHud.screenW - groupedHud.width - 8, Math.round(wx + p.x - sx)))
                        groupedHud._dragY = Math.max(groupedHud.barSafeTop, Math.min(groupedHud.screenH - groupedHud.height - groupedHud.barSafeBottom, Math.round(wy + p.y - sy)))
                    }
                    onReleased: {
                        if (!groupedHud.dragging) return
                        const finalX = Math.round(groupedHud._dragX)
                        const finalY = Math.round(groupedHud._dragY)
                        ArawatoConfig.setWidgetLayout(groupedHud.screenName, "grouped", { x: finalX, y: finalY })
                        groupedHud.dragging = false
                    }
                    onCanceled: groupedHud.dragging = false
                }
            }
            WidgetMiniChip { label: Translation.tr("SPLIT"); active: true; onClicked: ArawatoConfig.setValue("widgets.grouped", false) }
            WidgetMiniChip { label: Translation.tr("CLK"); active: groupedHud.showClock; onClicked: ArawatoConfig.setValue("widgets.showClock", !groupedHud.showClock) }
            WidgetMiniChip { label: Translation.tr("WTH"); active: groupedHud.showWeather; onClicked: ArawatoConfig.setValue("widgets.showWeather", !groupedHud.showWeather) }
            WidgetMiniChip { label: Translation.tr("MED"); active: groupedHud.showMedia; onClicked: ArawatoConfig.setValue("widgets.showMedia", !groupedHud.showMedia) }
            WidgetMiniChip { label: "×"; danger: true; onClicked: ArawatoConfig.setValue("widgets.enabled", false) }
        }

        GridLayout {
            visible: groupedHud.showClock || groupedHud.showWeather
            Layout.fillWidth: true
            columns: groupedHud.compactCols ? 1 : 2
            columnSpacing: 8; rowSpacing: 8

            Rectangle {
                visible: groupedHud.showClock; Layout.fillWidth: true; implicitHeight: gClkCol.implicitHeight + 14
                color: ArawatoStyle.panelSurface; border.width: 1; border.color: ArawatoStyle.dim
                ColumnLayout {
                    id: gClkCol; anchors.fill: parent; anchors.margins: 7; spacing: 3
                    Text { text: "┤ " + Translation.tr("HOUR & DATE") + " ├"; color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1) }
                    Text { text: Qt.formatTime(groupedHud.now, ArawatoStyle.lowPower ? "HH:mm" : "HH:mm:ss"); color: ArawatoStyle.bone; font.family: ArawatoStyle.fontDisplay; font.pixelSize: Math.round(36 * ArawatoStyle.fontScale); font.letterSpacing: 2 }
                    Text { text: Qt.formatDate(groupedHud.now, "ddd dd MMM yyyy").toUpperCase(); color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true }
                    Text { text: Translation.tr("TZ") + ": " + Qt.formatDateTime(groupedHud.now, "t"); color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1) }
                }
            }

            Rectangle {
                visible: groupedHud.showWeather; Layout.fillWidth: true; implicitHeight: gWthCol.implicitHeight + 14
                color: ArawatoStyle.panelSurface; border.width: 1; border.color: ArawatoStyle.dim
                ColumnLayout {
                    id: gWthCol; anchors.fill: parent; anchors.margins: 7; spacing: 3
                    Text { text: "┤ " + Translation.tr("WEATHER") + " ├"; color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1) }
                    Text { Layout.fillWidth: true; text: "[*] " + groupedHud.tempStr + " / " + groupedHud.cityStr; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textUi; font.bold: true; elide: Text.ElideRight }
                    Text { Layout.fillWidth: true; text: Translation.tr("Humidity") + ": " + groupedHud.humStr + " | " + Translation.tr("Wind") + ": " + groupedHud.windStr; color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1); elide: Text.ElideRight }
                    Text { Layout.fillWidth: true; text: Translation.tr("Sky") + ": " + groupedHud.skyStr; color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1); elide: Text.ElideRight }
                }
            }
        }

        Rectangle {
            visible: groupedHud.showMedia; Layout.fillWidth: true; implicitHeight: gMedOuter.implicitHeight + 14
            color: ArawatoStyle.panelSurface; border.width: 1; border.color: ArawatoStyle.dim
            ColumnLayout {
                id: gMedOuter; anchors.fill: parent; anchors.margins: 7; spacing: 6
                Text { text: "┤ " + Translation.tr("MEDIA PLAYER") + " ├"; color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1) }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        readonly property int boxSize: groupedHud.width < 360 ? 60 : 74
                        Layout.preferredWidth: boxSize; Layout.preferredHeight: boxSize; Layout.alignment: Qt.AlignVCenter
                        color: ArawatoStyle.carbon; border.width: 1; border.color: groupedHud.isPlaying ? ArawatoStyle.crimson : ArawatoStyle.dim
                        clip: true

                        Image {
                            anchors.fill: parent; anchors.margins: 2
                            source: groupedHud.trackArt
                            fillMode: Image.PreserveAspectCrop
                            sourceSize.width: 150; sourceSize.height: 150
                            asynchronous: true
                            cache: false
                            visible: groupedHud.trackArt.length > 0 && status === Image.Ready
                        }
                        Text {
                            visible: groupedHud.trackArt.length === 0
                            anchors.centerIn: parent
                            text: "♪"
                            color: groupedHud.isPlaying ? ArawatoStyle.crimson : ArawatoStyle.mute
                            font.family: ArawatoStyle.fontDisplay
                            font.pixelSize: Math.round(28 * ArawatoStyle.fontScale)
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 4
                        Text { Layout.fillWidth: true; text: Translation.tr("ARTIST") + ": " + groupedHud.trackArtist; color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1); elide: Text.ElideRight }
                        Text { Layout.fillWidth: true; text: groupedHud.trackTitle; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true; elide: Text.ElideRight }
                        RowLayout {
                            Layout.fillWidth: true; spacing: 6
                            Text { Layout.fillWidth: true; text: groupedHud.fmtDuration(groupedHud.trackPos) + " / " + groupedHud.fmtDuration(groupedHud.trackLen); color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1) }
                            Text { text: "[◀◀]"; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1); MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (groupedHud.player) groupedHud.player.previous() } }
                            Text { text: groupedHud.isPlaying ? "[❚❚]" : "[▶]"; color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1); font.bold: true; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (groupedHud.player) groupedHud.player.togglePlaying() } }
                            Text { text: "[▶▶]"; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1); MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (groupedHud.player) groupedHud.player.next() } }
                        }
                        Text { Layout.fillWidth: true; text: groupedHud.progressLine(groupedHud.trackRatio, Math.max(12, Math.floor((groupedHud.width - 140) / 8))); color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1); elide: Text.ElideRight }
                        Rectangle {
                            visible: groupedHud.showVisualizer; Layout.fillWidth: true; implicitHeight: 20; color: ArawatoStyle.carbon; border.width: 1; border.color: ArawatoStyle.dim
                            Row {
                                anchors.fill: parent; anchors.margins: 3; spacing: 2
                                Repeater {
                                    model: groupedHud.cavaBars
                                    delegate: Item {
                                        required property var modelData
                                        readonly property real level: groupedHud.isPlaying ? (Number(modelData) / 100.0) : 0.12
                                        width: Math.max(2, (parent.width - 46) / 24)
                                        height: parent.height
                                        Rectangle {
                                            width: parent.width
                                            height: Math.max(2, Math.round(parent.height * parent.level))
                                            y: parent.height - height
                                            color: groupedHud.isPlaying ? ArawatoStyle.crimson : ArawatoStyle.dim
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        anchors.right: parent.right; anchors.bottom: parent.bottom; width: 14; height: 14
        color: gResMa.containsMouse || groupedHud.resizing ? ArawatoStyle.crimson : ArawatoStyle.graphite
        border.width: 1; border.color: ArawatoStyle.crimson
        Text { anchors.centerIn: parent; text: "◢"; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
        MouseArea {
            id: gResMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.SizeFDiagCursor
            property real sx: 0; property real sy: 0; property real sw: 476; property real sh: 260
            onDoubleClicked: ArawatoConfig.setWidgetLayout(groupedHud.screenName, "grouped", { w: 476, h: 0 })
            onPressed: mouse => {
                const p = mapToItem(groupedHud.boundsHost, mouse.x, mouse.y)
                sx = p.x; sy = p.y; sw = groupedHud.width; sh = groupedHud.height
                groupedHud._resizeW = sw; groupedHud._resizeH = sh
                groupedHud.resizing = true
            }
            onPositionChanged: mouse => {
                if (!groupedHud.resizing) return
                const p = mapToItem(groupedHud.boundsHost, mouse.x, mouse.y)
                groupedHud._resizeW = Math.max(320, Math.min(860, Math.round(sw + p.x - sx)))
                groupedHud._resizeH = Math.max(groupedHud.autoH, Math.min(720, Math.round(sh + p.y - sy)))
            }
            onReleased: {
                if (!groupedHud.resizing) return
                const finalW = Math.round(groupedHud._resizeW)
                const finalH = Math.round(groupedHud._resizeH)
                ArawatoConfig.setWidgetLayout(groupedHud.screenName, "grouped", { w: finalW, h: finalH })
                groupedHud.resizing = false
            }
            onCanceled: groupedHud.resizing = false
        }
    }
}
