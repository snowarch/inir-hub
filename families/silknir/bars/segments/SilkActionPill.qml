pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.silknir.core

// Reusable compact interactive pill for non-expanding bar segments (Apps, Workspaces,
// Battery, RAM, CPU, Network, Updates, Tray, Dock toggle). Adapts automatically to
// SilkConfig.barStyle (capsules vs ribbon/filigree/hairline) and SilkSurfaceEffect.
Item {
    id: root

    property string edge: "top"
    property string align: "end"
    property var targetScreen: null
    property var barSurface: null
    property bool active: false
    property bool clickable: true
    property real minWidth: 56

    default property alias pillContent: contentRow.data

    signal triggered()

    readonly property bool embedded: SilkConfig.barStyle !== "capsules"
    readonly property bool hovered: Boolean(root.barSurface && root.barSurface.pointerWithin(pillBg))

    implicitWidth: Math.max(root.minWidth, contentRow.implicitWidth + (root.embedded ? 16 : 24))
    implicitHeight: 36

    // Optional 2 px halo in capsules silhouette
    Rectangle {
        anchors.fill: pillBg
        anchors.margins: -2
        visible: root.visible && !root.embedded && SilkConfig.haloEffective
        radius: pillBg.radius + 2
        color: "transparent"
        border.width: 2
        border.color: (root.active || root.hovered) ? SilkStyle.colorHaloActive : SilkStyle.colorHaloIdle
    }

    Rectangle {
        id: pillBg
        anchors.fill: parent
        anchors.topMargin: root.embedded ? 3 : 0
        anchors.bottomMargin: root.embedded ? 3 : 0
        radius: root.embedded ? SilkStyle.radiusChip : 18
        clip: true
        color: root.embedded
            ? (root.active ? SilkStyle.fillActive : (root.hovered ? SilkStyle.fillHover : "transparent"))
            : SilkStyle.surfaceCardFill(SilkConfig.panelAlpha)
        border.width: root.embedded ? (root.active ? 1 : 0) : 1
        border.color: root.active
            ? SilkStyle.colorAmber
            : (root.hovered ? SilkStyle.colorSilk : SilkStyle.colorPanelBorder)

        SilkSurfaceEffect {
            enabled: !root.embedded
            targetRadius: pillBg.radius
            alphaPercent: SilkConfig.panelAlpha
            accentActive: root.active
            hovered: root.hovered
        }

        Row {
            id: contentRow
            anchors.centerIn: parent
            spacing: 6
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.clickable
            cursorShape: root.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
            acceptedButtons: Qt.LeftButton
            onClicked: root.triggered()
        }
    }
}
