pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.services
import qs.modules.silknir.core

// Single app tile for SilkDock: icon with optional non-Qt5Compat MultiEffect accent tint,
// running/focused indicators, hover tooltip trigger and left/middle/right mouse actions.
Item {
    id: root

    required property var itemData
    required property string dockPosition // "bottom" | "left" | "right"
    property int iconSize: SilkConfig.dockIconSize

    signal activated(var data)
    signal middleTriggered(var data)
    signal contextRequested(var data, Item anchorItem)
    signal hoverUpdated(var data, bool hovered)

    readonly property bool isVertical: root.dockPosition === "left" || root.dockPosition === "right"
    readonly property bool isRunning: Boolean(root.itemData?.running)
    readonly property bool isFocused: Boolean(root.itemData?.focused)
    readonly property int winCount: Number(root.itemData?.windows?.length ?? 0)
    readonly property bool isHot: root.isFocused || tileMa.containsMouse
    readonly property int slotSize: root.iconSize + 14

    implicitWidth: root.slotSize
    implicitHeight: root.slotSize

    Rectangle {
        id: tileBg
        anchors.fill: parent
        radius: SilkStyle.iconRadius(root.slotSize)
        color: tileMa.containsMouse
            ? SilkStyle.fillHover
            : (root.isFocused ? SilkStyle.fillActive : "transparent")
        border.width: root.isHot ? 1 : 0
        border.color: root.isFocused ? SilkStyle.colorAmber : SilkStyle.colorPanelBorder

        Behavior on color {
            enabled: root.visible && SilkConfig.motionEffective
            ColorAnimation { duration: SilkStyle.feedbackDuration }
        }

        Image {
            id: iconImg
            anchors.centerIn: parent
            width: root.iconSize
            height: root.iconSize
            source: String(root.itemData?.icon ?? "")
            sourceSize.width: Math.max(32, root.iconSize * 2)
            sourceSize.height: Math.max(32, root.iconSize * 2)
            asynchronous: true
            smooth: true
            visible: source.toString().length > 0 && status !== Image.Error
            opacity: root.isRunning ? 1.0 : 0.80

            // Opt-in subtle accent tint via QtQuick.Effects.MultiEffect (0 Qt5Compat, off by default & in eco/memoryOver)
            layer.enabled: SilkConfig.dockTintEffective && iconImg.visible && iconImg.status === Image.Ready
            layer.smooth: true
            layer.effect: MultiEffect {
                autoPaddingEnabled: false
                saturation: root.isHot ? -0.35 : -0.72
                colorization: root.isHot ? 0.52 : (root.isRunning ? 0.34 : 0.24)
                colorizationColor: SilkStyle.colorAmber
            }
        }

        Text {
            visible: !iconImg.visible
            anchors.centerIn: parent
            text: String(root.itemData?.name || root.itemData?.appId || "?").slice(0, 1).toUpperCase()
            font.family: SilkStyle.fontDisplay
            font.pixelSize: SilkStyle.typeTitle
            font.weight: Font.DemiBold
            color: root.isHot ? SilkStyle.colorAmber : SilkStyle.colorSilk
        }

        // Running / focused indicator along screen-facing edge
        Row {
            visible: root.isRunning && !root.isVertical
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 2
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 3

            Rectangle {
                width: root.isFocused ? 14 : 5
                height: 3
                radius: 1.5
                color: root.isFocused ? SilkStyle.colorAmber : SilkStyle.colorSilk
            }
            Rectangle {
                visible: root.winCount > 1
                width: 3
                height: 3
                radius: 1.5
                color: SilkStyle.colorBone
            }
        }

        Column {
            visible: root.isRunning && root.isVertical
            anchors.left: root.dockPosition === "left" ? parent.left : undefined
            anchors.leftMargin: root.dockPosition === "left" ? 2 : 0
            anchors.right: root.dockPosition === "right" ? parent.right : undefined
            anchors.rightMargin: root.dockPosition === "right" ? 2 : 0
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3

            Rectangle {
                width: 3
                height: root.isFocused ? 14 : 5
                radius: 1.5
                color: root.isFocused ? SilkStyle.colorAmber : SilkStyle.colorSilk
            }
            Rectangle {
                visible: root.winCount > 1
                width: 3
                height: 3
                radius: 1.5
                color: SilkStyle.colorBone
            }
        }

        MouseArea {
            id: tileMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            onContainsMouseChanged: root.hoverUpdated(root.itemData, tileMa.containsMouse)
            onClicked: mouse => {
                mouse.accepted = true
                if (mouse.button === Qt.RightButton) {
                    root.contextRequested(root.itemData, root)
                } else if (mouse.button === Qt.MiddleButton) {
                    root.middleTriggered(root.itemData)
                } else {
                    root.activated(root.itemData)
                }
            }
        }
    }
}
