pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import QtQuick.Layouts
import qs.modules.arawato.style

Rectangle {
    id: groupedHud
    required property Item boundsHost
    required property date now
    required property var player
    required property bool isPlaying
    required property string trackTitle
    required property string trackArtist
    required property string tempStr
    required property string cityStr
    required property string skyStr
    required property bool showClock
    required property bool showWeather
    required property bool showMedia

    property bool dragging: false
    property bool resizing: false
    readonly property var wCfg: ArawatoStyle.cfg?.widgets
    readonly property int barSafeTop: ArawatoStyle.barHeight + ArawatoStyle.barMargin * 2 + 12
    readonly property int barSafeBottom: ArawatoStyle.barHeight + ArawatoStyle.barMargin * 2 + 12
    readonly property int screenW: boundsHost.width > 0 ? boundsHost.width : 1366
    readonly property int screenH: boundsHost.height > 0 ? boundsHost.height : 768
    readonly property int cfgW: Math.max(300, Math.min(860, wCfg?.width ?? 460))
    readonly property int cfgH: wCfg?.height ?? 0
    readonly property int autoH: gCol.implicitHeight + 16
    readonly property bool compactCols: width < 400

    width: cfgW
    height: cfgH > 0 ? Math.max(autoH, Math.min(720, cfgH)) : autoH
    x: Math.max(8, Math.min(Math.max(8, screenW - width - 8), (wCfg?.x ?? -1) >= 0 ? wCfg.x : Math.max(16, screenW - width - 18)))
    y: Math.max(barSafeTop, Math.min(Math.max(barSafeTop, screenH - height - barSafeBottom), (wCfg?.y ?? -1) >= 0 ? wCfg.y : barSafeTop))

    color: ArawatoStyle.carbonSurface
    border.width: ArawatoStyle.borderWidth
    border.color: (dragging || resizing) ? ArawatoStyle.crimson : ArawatoStyle.dim

    ColumnLayout {
        id: gCol
        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 8; spacing: 8

        RowLayout {
            Layout.fillWidth: true; spacing: 4
            Rectangle {
                Layout.fillWidth: true; implicitHeight: 20
                color: gDragMa.containsMouse || groupedHud.dragging ? ArawatoStyle.graphiteHover : ArawatoStyle.graphite
                border.width: 1; border.color: ArawatoStyle.dim
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 6; spacing: 4
                    Text { text: "✥"; color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
                    Text { Layout.fillWidth: true; text: Translation.tr("WIDGETS HUD (GROUPED)"); color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1); font.bold: true; elide: Text.ElideRight }
                }
                MouseArea {
                    id: gDragMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.OpenHandCursor
                    property real sx: 0; property real sy: 0; property real wx: 0; property real wy: 0
                    onPressed: mouse => { const p = mapToItem(groupedHud.boundsHost, mouse.x, mouse.y); sx = p.x; sy = p.y; wx = groupedHud.x; wy = groupedHud.y; groupedHud.dragging = true }
                    onPositionChanged: mouse => { if (!groupedHud.dragging) return; const p = mapToItem(groupedHud.boundsHost, mouse.x, mouse.y); groupedHud.x = Math.max(8, Math.min(groupedHud.screenW - groupedHud.width - 8, Math.round(wx + p.x - sx))); groupedHud.y = Math.max(groupedHud.barSafeTop, Math.min(groupedHud.screenH - groupedHud.height - groupedHud.barSafeBottom, Math.round(wy + p.y - sy))) }
                    onReleased: { groupedHud.dragging = false; ArawatoStyle.setConfigValue("widgets.x", Math.round(groupedHud.x)); ArawatoStyle.setConfigValue("widgets.y", Math.round(groupedHud.y)) }
                }
            }
            WidgetMiniChip { label: Translation.tr("SPLIT"); active: true; onClicked: ArawatoStyle.setConfigValue("widgets.grouped", false) }
            WidgetMiniChip { label: Translation.tr("CLK"); active: groupedHud.showClock; onClicked: ArawatoStyle.setConfigValue("widgets.showClock", !groupedHud.showClock) }
            WidgetMiniChip { label: Translation.tr("WTH"); active: groupedHud.showWeather; onClicked: ArawatoStyle.setConfigValue("widgets.showWeather", !groupedHud.showWeather) }
            WidgetMiniChip { label: Translation.tr("MED"); active: groupedHud.showMedia; onClicked: ArawatoStyle.setConfigValue("widgets.showMedia", !groupedHud.showMedia) }
            WidgetMiniChip { label: "×"; danger: true; onClicked: ArawatoStyle.setConfigValue("widgets.enabled", false) }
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
                    Text { text: Qt.formatTime(groupedHud.now, ArawatoStyle.lowPower ? "HH:mm" : "HH:mm:ss"); color: ArawatoStyle.bone; font.family: ArawatoStyle.fontDisplay; font.pixelSize: Math.round(36 * ArawatoStyle.fontScale) }
                    Text { text: Qt.formatDate(groupedHud.now, "ddd dd MMM yyyy").toUpperCase(); color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true }
                }
            }

            Rectangle {
                visible: groupedHud.showWeather; Layout.fillWidth: true; implicitHeight: gWthCol.implicitHeight + 14
                color: ArawatoStyle.panelSurface; border.width: 1; border.color: ArawatoStyle.dim
                ColumnLayout {
                    id: gWthCol; anchors.fill: parent; anchors.margins: 7; spacing: 3
                    Text { text: "┤ " + Translation.tr("WEATHER") + " ├"; color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1) }
                    Text { Layout.fillWidth: true; text: "[*] " + groupedHud.tempStr + " / " + groupedHud.cityStr; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textUi; font.bold: true; elide: Text.ElideRight }
                    Text { Layout.fillWidth: true; text: Translation.tr("Sky") + ": " + groupedHud.skyStr; color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1); elide: Text.ElideRight }
                }
            }
        }

        Rectangle {
            visible: groupedHud.showMedia; Layout.fillWidth: true; implicitHeight: gMedCol.implicitHeight + 14
            color: ArawatoStyle.panelSurface; border.width: 1; border.color: ArawatoStyle.dim
            ColumnLayout {
                id: gMedCol; anchors.fill: parent; anchors.margins: 7; spacing: 4
                Text { text: "┤ " + Translation.tr("MEDIA PLAYER") + " ├"; color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1) }
                Text { Layout.fillWidth: true; text: groupedHud.trackTitle + " — " + groupedHud.trackArtist; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true; elide: Text.ElideRight }
                RowLayout {
                    spacing: 12
                    Text { text: "[◀◀]"; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (groupedHud.player) groupedHud.player.previous() } }
                    Text { text: groupedHud.isPlaying ? "[❚❚]" : "[▶]"; color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (groupedHud.player) groupedHud.player.togglePlaying() } }
                    Text { text: "[▶▶]"; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (groupedHud.player) groupedHud.player.next() } }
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
            property real sx: 0; property real sy: 0; property real sw: 460; property real sh: 240
            onPressed: mouse => { const p = mapToItem(groupedHud.boundsHost, mouse.x, mouse.y); sx = p.x; sy = p.y; sw = groupedHud.width; sh = groupedHud.height; groupedHud.resizing = true }
            onPositionChanged: mouse => { if (!groupedHud.resizing) return; const p = mapToItem(groupedHud.boundsHost, mouse.x, mouse.y); groupedHud.width = Math.max(300, Math.min(860, Math.round(sw + p.x - sx))); groupedHud.height = Math.max(groupedHud.autoH, Math.min(720, Math.round(sh + p.y - sy))) }
            onReleased: { groupedHud.resizing = false; ArawatoStyle.setConfigValue("widgets.width", Math.round(groupedHud.width)); ArawatoStyle.setConfigValue("widgets.height", Math.round(groupedHud.height)) }
        }
    }
}
