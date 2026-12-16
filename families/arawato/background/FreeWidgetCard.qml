pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.arawato.style

Rectangle {
    id: fcard
    required property Item boundsHost
    property string screenName: ""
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
    readonly property var screenRec: ArawatoConfig.getWidgetLayout(fcard.screenName, fcard.cfgPrefix)
    readonly property int barSafeTop: ArawatoStyle.barHeight + ArawatoStyle.barMargin * 2 + 12
    readonly property int barSafeBottom: ArawatoStyle.barHeight + ArawatoStyle.barMargin * 2 + 12
    readonly property int screenW: boundsHost.width > 0 ? boundsHost.width : 1366
    readonly property int screenH: boundsHost.height > 0 ? boundsHost.height : 768

    readonly property int savedX: {
        void ArawatoConfig.revision
        if (screenRec && screenRec.x !== undefined && Number(screenRec.x) >= 0) return Math.round(Number(screenRec.x))
        return wCfg ? Number(wCfg[cfgPrefix + "X"] ?? -1) : -1
    }
    readonly property int savedY: {
        void ArawatoConfig.revision
        if (screenRec && screenRec.y !== undefined && Number(screenRec.y) >= 0) return Math.round(Number(screenRec.y))
        return wCfg ? Number(wCfg[cfgPrefix + "Y"] ?? -1) : -1
    }
    readonly property int savedW: {
        void ArawatoConfig.revision
        if (screenRec && screenRec.w !== undefined && Number(screenRec.w) > 0) return Math.round(Number(screenRec.w))
        return wCfg ? Number(wCfg[cfgPrefix + "W"] ?? defaultW) : defaultW
    }
    readonly property int savedH: {
        void ArawatoConfig.revision
        if (screenRec && screenRec.h !== undefined && Number(screenRec.h) >= 0) return Math.round(Number(screenRec.h))
        return wCfg ? Number(wCfg[cfgPrefix + "H"] ?? 0) : 0
    }
    readonly property int autoH: fCol.implicitHeight + 14

    property bool dragging: false
    property bool resizing: false
    property real _dragX: 0
    property real _dragY: 0
    property real _resizeW: defaultW
    property real _resizeH: autoH

    readonly property real resolvedW: Math.max(minW, Math.min(maxW, savedW > 0 ? savedW : defaultW))
    readonly property real resolvedH: savedH > 0 ? Math.max(autoH, Math.min(540, savedH)) : autoH
    readonly property real resolvedX: Math.max(8, Math.min(Math.max(8, screenW - resolvedW - 8), savedX >= 0 ? savedX : defaultX))
    readonly property real resolvedY: Math.max(barSafeTop, Math.min(Math.max(barSafeTop, screenH - resolvedH - barSafeBottom), savedY >= 0 ? savedY : defaultY))

    width: resizing ? _resizeW : resolvedW
    height: resizing ? _resizeH : resolvedH
    x: dragging ? _dragX : resolvedX
    y: dragging ? _dragY : resolvedY

    color: ArawatoStyle.panelSurface
    border.width: GlobalStates.widgetEditMode ? Math.max(2, ArawatoStyle.borderWidth) : ArawatoStyle.borderWidth
    border.color: (dragging || resizing || GlobalStates.widgetEditMode || fHover.hovered) ? ArawatoStyle.crimson : ArawatoStyle.dim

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
                border.color: (fDragMa.containsMouse || fcard.dragging || GlobalStates.widgetEditMode) ? ArawatoStyle.crimson : ArawatoStyle.dim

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
                    onPressed: mouse => {
                        const p = mapToItem(fcard.boundsHost, mouse.x, mouse.y)
                        sx = p.x; sy = p.y; wx = fcard.x; wy = fcard.y
                        fcard._dragX = wx; fcard._dragY = wy
                        fcard.dragging = true
                    }
                    onPositionChanged: mouse => {
                        if (!fcard.dragging) return
                        const p = mapToItem(fcard.boundsHost, mouse.x, mouse.y)
                        const snapped = fcard.boundsHost.snapPosition(fcard, wx + (p.x - sx), wy + (p.y - sy), fcard.width, fcard.height)
                        fcard._dragX = snapped.x
                        fcard._dragY = snapped.y
                    }
                    onReleased: {
                        if (!fcard.dragging) return
                        const finalX = Math.round(fcard._dragX)
                        const finalY = Math.round(fcard._dragY)
                        ArawatoConfig.setWidgetLayout(fcard.screenName, fcard.cfgPrefix, { x: finalX, y: finalY })
                        fcard.dragging = false
                    }
                    onCanceled: fcard.dragging = false
                }
            }

            WidgetMiniChip { label: Translation.tr("GRP"); onClicked: ArawatoConfig.setValue("widgets.grouped", true) }
            WidgetMiniChip { label: "×"; danger: true; onClicked: ArawatoConfig.setValue("widgets." + fcard.showKey, false) }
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
            onDoubleClicked: ArawatoConfig.setWidgetLayout(fcard.screenName, fcard.cfgPrefix, { w: fcard.defaultW, h: 0 })
            onPressed: mouse => {
                const p = mapToItem(fcard.boundsHost, mouse.x, mouse.y)
                sx = p.x; sy = p.y; sw = fcard.width; sh = fcard.height
                fcard._resizeW = sw; fcard._resizeH = sh
                fcard.resizing = true
            }
            onPositionChanged: mouse => {
                if (!fcard.resizing) return
                const p = mapToItem(fcard.boundsHost, mouse.x, mouse.y)
                fcard._resizeW = Math.max(fcard.minW, Math.min(Math.min(fcard.maxW, fcard.screenW - fcard.x - 8), Math.round(sw + (p.x - sx))))
                fcard._resizeH = Math.max(fcard.autoH, Math.min(Math.min(540, fcard.screenH - fcard.y - fcard.barSafeBottom), Math.round(sh + (p.y - sy))))
            }
            onReleased: {
                if (!fcard.resizing) return
                const finalW = Math.round(fcard._resizeW)
                const finalH = Math.round(fcard._resizeH)
                ArawatoConfig.setWidgetLayout(fcard.screenName, fcard.cfgPrefix, { w: finalW, h: finalH })
                fcard.resizing = false
            }
            onCanceled: fcard.resizing = false
        }
    }
}
