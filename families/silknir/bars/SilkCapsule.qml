pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.silknir.core
import qs.modules.silknir.frame

// Deep capsule module: fixed layout slot (zero neighbor reflow), morphing dark-glass shell,
// Silksong ornaments unloaded while open, and lazy-loaded expanded body (active only when open).
Item {
    id: root

    required property string surfaceId
    property string edge: "top" // "top" | "bottom"
    property string align: edge === "top" ? "end" : "start"
    property bool embedded: SilkConfig.barStyle !== "capsules"
    property var targetScreen: null
    property real closedWidth: 148
    property real openWidth: 324
    property real openHeight: 272
    property url bodySource: ""
    property bool hovered: false

    default property alias miniContent: miniHost.data

    readonly property bool isTop: root.edge === "top"
    readonly property string screenName: root.targetScreen?.name ?? ""
    readonly property bool isTargetScreen: (SilkState.targetScreen?.name ?? "") === root.screenName
    readonly property bool open: SilkState.worn
        && SilkState.openCapsule === root.surfaceId
        && root.isTargetScreen
    readonly property Item hitItem: shellBox

    implicitWidth: root.closedWidth
    implicitHeight: 36
    z: root.open ? 40 : 1

    function toggleSelf(): void {
        if (root.open) {
            SilkState.close(root.surfaceId)
        } else {
            SilkState.open(root.surfaceId)
            if (root.screenName.length > 0)
                SilkState.targetOutput = root.screenName
        }
    }

    Item {
        id: shellBox
        anchors.top: root.isTop ? root.top : undefined
        anchors.bottom: !root.isTop ? root.bottom : undefined
        anchors.right: root.align === "end" ? root.right : undefined
        anchors.left: root.align === "start" ? root.left : undefined
        anchors.horizontalCenter: root.align === "center" ? root.horizontalCenter : undefined

        width: root.closedWidth
        height: 36

        // Optional 2 px translucent halo (off in eco / performance.lowPower and when embedded closed)
        Rectangle {
            anchors.fill: bodyBg
            anchors.margins: -2
            visible: root.visible && SilkConfig.haloEffective && (!root.embedded || root.open)
            radius: bodyBg.radius + 2
            color: "transparent"
            border.width: 2
            border.color: (root.open || root.hovered) ? SilkStyle.colorHaloActive : SilkStyle.colorHaloIdle

            Behavior on border.color {
                enabled: root.visible && SilkConfig.motionEffective
                ColorAnimation { duration: SilkStyle.feedbackDuration }
            }

            scale: (root.open && SilkStyle.panelMotionLiquid) ? 1.03 : 1.0
            Behavior on scale {
                enabled: root.visible && SilkStyle.panelMotionEnabled
                NumberAnimation {
                    duration: root.open ? SilkStyle.panelOpenDuration : SilkStyle.panelCloseDuration
                    easing.type: root.open ? SilkStyle.panelOpenEasing : SilkStyle.panelCloseEasing
                    easing.overshoot: SilkStyle.panelLiquidOvershoot
                }
            }
        }

        // Dark-glass capsule pill (expanded body mounts in SilkBarSurface's dedicated Overlay popup PanelWindow)
        Rectangle {
            id: bodyBg
            anchors.fill: parent
            radius: root.embedded ? SilkStyle.radiusChip : 18
            color: (root.embedded && !root.open)
                ? (root.hovered ? SilkStyle.fillHover : "transparent")
                : SilkStyle.surfaceCardFill(SilkConfig.panelAlpha)
            border.width: (root.embedded && !root.open) ? 0 : 1
            border.color: root.open
                ? SilkStyle.colorAmber
                : (root.hovered ? SilkStyle.colorSilk : SilkStyle.colorPanelBorder)
            clip: true

            SilkSurfaceEffect {
                enabled: !root.embedded || root.open
                targetRadius: bodyBg.radius
                alphaPercent: SilkConfig.panelAlpha
                accentActive: root.open
                hovered: root.hovered
            }

            Behavior on border.color {
                enabled: root.visible && SilkConfig.motionEffective
                ColorAnimation { duration: SilkStyle.feedbackDuration }
            }

            scale: (root.open && SilkStyle.panelMotionLiquid) ? 1.03 : 1.0
            Behavior on scale {
                enabled: root.visible && SilkStyle.panelMotionEnabled
                NumberAnimation {
                    duration: root.open ? SilkStyle.panelOpenDuration : SilkStyle.panelCloseDuration
                    easing.type: root.open ? SilkStyle.panelOpenEasing : SilkStyle.panelCloseEasing
                    easing.overshoot: SilkStyle.panelLiquidOvershoot
                }
            }

            Item {
                id: miniStrip
                anchors.fill: parent

                Row {
                    id: miniHost
                    anchors.centerIn: parent
                    spacing: 8
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton
                    onClicked: root.toggleSelf()
                }
            }
        }

        // Silksong ornaments (loaded only in capsules silhouette while closed)
        SilkCrest {
            anchors.horizontalCenter: shellBox.horizontalCenter
            anchors.top: root.isTop ? shellBox.top : undefined
            anchors.topMargin: root.isTop ? -12 : 0
            anchors.bottom: !root.isTop ? shellBox.bottom : undefined
            anchors.bottomMargin: !root.isTop ? -12 : 0
            width: 112
            height: 14
            visible: root.visible && !root.open && !root.embedded
            strokeColor: root.hovered ? SilkStyle.colorAmber : SilkStyle.colorSilk
            transform: Scale {
                origin.y: 7
                yScale: root.isTop ? 1 : -1
            }
        }

        SilkNeedle {
            anchors.verticalCenter: shellBox.verticalCenter
            anchors.right: shellBox.left
            anchors.rightMargin: -2
            visible: root.visible && !root.open && !root.embedded
            strokeColor: root.hovered ? SilkStyle.colorAmber : SilkStyle.colorSilk
        }

        SilkNeedle {
            anchors.verticalCenter: shellBox.verticalCenter
            anchors.left: shellBox.right
            anchors.leftMargin: -2
            mirrored: true
            visible: root.visible && !root.open && !root.embedded
            strokeColor: root.hovered ? SilkStyle.colorAmber : SilkStyle.colorSilk
        }

        SilkBloom {
            anchors.horizontalCenter: shellBox.horizontalCenter
            anchors.bottom: root.isTop ? shellBox.bottom : undefined
            anchors.bottomMargin: root.isTop ? -8 : 0
            anchors.top: !root.isTop ? shellBox.top : undefined
            anchors.topMargin: !root.isTop ? -8 : 0
            size: 15
            visible: root.visible && !root.open && !root.embedded
            strokeColor: root.hovered ? SilkStyle.colorAmber : SilkStyle.colorSilk
        }
    }
}
