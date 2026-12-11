pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import QtQuick.Layouts
import qs.modules.arawato.style

Rectangle {
    id: fcard
    required property Item boundsHost
    property string headerTitle: ""
    property string cfgPrefix: ""
    property string showKey: ""
    property int defaultX: 16
    property int defaultY: 48
    property int defaultW: 230
    property int minW: 190
    property int maxW: 640
    default property alias contentData: fBody.data

    readonly property var wCfg: ArawatoStyle.cfg?.widgets
    readonly property int barSafeTop: ArawatoStyle.barHeight + ArawatoStyle.barMargin * 2 + 12
    readonly property int barSafeBottom: ArawatoStyle.barHeight + ArawatoStyle.barMargin * 2 + 12
    readonly property int screenW: boundsHost.width > 0 ? boundsHost.width : 1366
    readonly property int screenH: boundsHost.height > 0 ? boundsHost.height : 768

    readonly property int savedX: wCfg ? (wCfg[cfgPrefix + "X"] ?? -1) : -1
    readonly property int savedY: wCfg ? (wCfg[cfgPrefix + "Y"] ?? -1) : -1
    readonly property int savedW: wCfg ? (wCfg[cfgPrefix + "W"] ?? defaultW) : defaultW
    readonly property int savedH: wCfg ? (wCfg[cfgPrefix + "H"] ?? 0) : 0
    readonly property int autoH: fCol.implicitHeight + 14

    property bool dragging: false
    property bool resizing: false

    width: Math.max(minW, Math.min(maxW, savedW > 0 ? savedW : defaultW))
    height: savedH > 0 ? Math.max(autoH, Math.min(540, savedH)) : autoH
    x: Math.max(8, Math.min(Math.max(8, screenW - width - 8), savedX >= 0 ? savedX : defaultX))
    y: Math.max(barSafeTop, Math.min(Math.max(barSafeTop, screenH - height - barSafeBottom), savedY >= 0 ? savedY : defaultY))

    color: ArawatoStyle.panelSurface
    border.width: ArawatoStyle.borderWidth
    border.color: (dragging || resizing || fHover.hovered) ? ArawatoStyle.crimson : ArawatoStyle.dim

    Rectangle {
        visible: ArawatoStyle.glowEnabled && (fcard.dragging || fcard.resizing || fHover.hovered)
        anchors.fill: parent
        anchors.margins: -2
        color: "transparent"
        border.width: 2
        border.color: ArawatoStyle.neonGlow
    }

    HoverHandler { id: fHover }

    ColumnLayout {
        id: fCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 7
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 18
                color: fDragMa.containsMouse || fcard.dragging ? ArawatoStyle.graphiteHover : ArawatoStyle.carbon
                border.width: 1
                border.color: fDragMa.containsMouse || fcard.dragging ? ArawatoStyle.crimson : ArawatoStyle.dim

                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 5; anchors.rightMargin: 5; spacing: 4
                    Text { text: "✥"; color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1) }
                    Text { Layout.fillWidth: true; text: fcard.headerTitle; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1); font.bold: true; elide: Text.ElideRight }
                }

                MouseArea {
                    id: fDragMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: fcard.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    property real sx: 0; property real sy: 0; property real wx: 0; property real wy: 0
                    onPressed: mouse => { const p = mapToItem(fcard.boundsHost, mouse.x, mouse.y); sx = p.x; sy = p.y; wx = fcard.x; wy = fcard.y; fcard.dragging = true }
                    onPositionChanged: mouse => {
                        if (!fcard.dragging) return
                        const p = mapToItem(fcard.boundsHost, mouse.x, mouse.y)
                        const snapped = fcard.boundsHost.snapPosition(fcard, wx + (p.x - sx), wy + (p.y - sy), fcard.width, fcard.height)
                        fcard.x = snapped.x; fcard.y = snapped.y
                    }
                    onReleased: {
                        if (!fcard.dragging) return
                        fcard.dragging = false
                        ArawatoStyle.setConfigValue("widgets." + fcard.cfgPrefix + "X", Math.round(fcard.x))
                        ArawatoStyle.setConfigValue("widgets." + fcard.cfgPrefix + "Y", Math.round(fcard.y))
                    }
                }
            }

            WidgetMiniChip { label: Translation.tr("GRP"); onClicked: ArawatoStyle.setConfigValue("widgets.grouped", true) }
            WidgetMiniChip { label: "×"; danger: true; onClicked: ArawatoStyle.setConfigValue("widgets." + fcard.showKey, false) }
        }

        ColumnLayout { id: fBody; Layout.fillWidth: true; spacing: 4 }
    }

    Rectangle {
        anchors.right: parent.right; anchors.bottom: parent.bottom; width: 14; height: 14
        color: fResMa.containsMouse || fcard.resizing ? ArawatoStyle.crimson : ArawatoStyle.graphite
        border.width: 1; border.color: ArawatoStyle.crimson
        Text { anchors.centerIn: parent; text: "◢"; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }

        MouseArea {
            id: fResMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.SizeFDiagCursor
            property real sx: 0; property real sy: 0; property real sw: 230; property real sh: 120
            onDoubleClicked: { ArawatoStyle.setConfigValue("widgets." + fcard.cfgPrefix + "W", fcard.defaultW); ArawatoStyle.setConfigValue("widgets." + fcard.cfgPrefix + "H", 0) }
            onPressed: mouse => { const p = mapToItem(fcard.boundsHost, mouse.x, mouse.y); sx = p.x; sy = p.y; sw = fcard.width; sh = fcard.height; fcard.resizing = true }
            onPositionChanged: mouse => {
                if (!fcard.resizing) return
                const p = mapToItem(fcard.boundsHost, mouse.x, mouse.y)
                fcard.width = Math.max(fcard.minW, Math.min(Math.min(fcard.maxW, fcard.screenW - fcard.x - 8), Math.round(sw + (p.x - sx))))
                fcard.height = Math.max(fcard.autoH, Math.min(Math.min(540, fcard.screenH - fcard.y - fcard.barSafeBottom), Math.round(sh + (p.y - sy))))
            }
            onReleased: {
                if (!fcard.resizing) return
                fcard.resizing = false
                ArawatoStyle.setConfigValue("widgets." + fcard.cfgPrefix + "W", Math.round(fcard.width))
                ArawatoStyle.setConfigValue("widgets." + fcard.cfgPrefix + "H", Math.round(fcard.height))
            }
        }
    }
}
