pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.modules.silknir.core

// Shared silhouette chrome behind the segment row when SilkConfig.barStyle !== "capsules".
// Modes:
// - "capsules": completely inactive (0 overhead; each segment owns its capsule shell).
// - "ribbon": continuous dark-glass silk ribbon with left/right SilkNeedle finials.
// - "filigree": framed ceremonial plate with Shape.CurveRenderer corner brackets under Loader.
// - "hairline": minimalist translucent strip with a crisp 2 px inner silk hairline.
Item {
    id: root

    required property string edge // "top" | "bottom"
    property string styleMode: SilkConfig.barStyle
    property bool hovered: false
    property bool active: false

    readonly property bool isRibbon: root.styleMode === "ribbon"
    readonly property bool isFiligree: root.styleMode === "filigree"
    readonly property bool isHairline: root.styleMode === "hairline"
    readonly property bool shown: root.visible && (root.isRibbon || root.isFiligree || root.isHairline)
    readonly property real resolvedRadius: root.isRibbon ? 18 : (root.isFiligree ? SilkStyle.radiusChip : SilkStyle.radiusChip)

    visible: root.styleMode !== "capsules"

    // Optional outer 2 px silk halo for ribbon & filigree
    Rectangle {
        anchors.fill: plate
        anchors.margins: -2
        visible: root.shown && !root.isHairline && SilkConfig.haloEffective
        radius: plate.radius + 2
        color: "transparent"
        border.width: 2
        border.color: (root.active || root.hovered) ? SilkStyle.colorHaloActive : SilkStyle.colorHaloIdle
    }

    // Main silhouette body
    Rectangle {
        id: plate
        anchors.fill: parent
        visible: root.shown
        radius: root.resolvedRadius
        clip: true
        color: root.isHairline
            ? SilkStyle.fillQuiet
            : SilkStyle.surfaceCardFill(SilkConfig.panelAlpha)
        border.width: root.isHairline ? 0 : 1
        border.color: root.active
            ? SilkStyle.colorAmber
            : (root.hovered ? SilkStyle.colorSilk : SilkStyle.colorPanelBorder)

        SilkSurfaceEffect {
            enabled: root.shown && !root.isHairline
            targetRadius: plate.radius
            alphaPercent: SilkConfig.panelAlpha
            accentActive: root.active
            hovered: root.hovered
        }

        // Filigree inner double-hairline trim
        Rectangle {
            visible: root.isFiligree
            anchors.fill: parent
            anchors.margins: 3
            radius: Math.max(2, plate.radius - 2)
            color: "transparent"
            border.width: 1
            border.color: SilkStyle.colorThread
        }

        // Hairline mode: crisp 2 px silk line along the screen-facing inner edge
        Rectangle {
            visible: root.isHairline
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: root.edge === "top" ? parent.bottom : undefined
            anchors.top: root.edge !== "top" ? parent.top : undefined
            height: 2
            radius: 1
            color: root.active
                ? SilkStyle.colorAmber
                : (root.hovered ? SilkStyle.colorSilk : SilkStyle.colorPanelBorder)
        }
    }

    // Ribbon mode: Silksong needle finials on left and right ends (lazy Loader)
    Loader {
        active: root.shown && root.isRibbon
        anchors.verticalCenter: plate.verticalCenter
        anchors.right: plate.left
        anchors.rightMargin: -2
        sourceComponent: SilkNeedle {
            strokeColor: (root.active || root.hovered) ? SilkStyle.colorAmber : SilkStyle.colorSilk
        }
    }
    Loader {
        active: root.shown && root.isRibbon
        anchors.verticalCenter: plate.verticalCenter
        anchors.left: plate.right
        anchors.leftMargin: -2
        sourceComponent: SilkNeedle {
            mirrored: true
            strokeColor: (root.active || root.hovered) ? SilkStyle.colorAmber : SilkStyle.colorSilk
        }
    }

    // Filigree mode: gilded corner accent brackets (Shape.CurveRenderer under Loader)
    Loader {
        active: root.shown && root.isFiligree
        anchors.fill: plate
        sourceComponent: Shape {
            id: filigreeShape
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            readonly property color strokeCol: (root.active || root.hovered) ? SilkStyle.colorAmber : SilkStyle.colorSilk

            ShapePath {
                strokeColor: filigreeShape.strokeCol
                strokeWidth: 1.5
                fillColor: "transparent"
                PathMove { x: 2; y: 11 }
                PathLine { x: 2; y: 2 }
                PathLine { x: 11; y: 2 }
                PathMove { x: Math.max(12, filigreeShape.width - 11); y: 2 }
                PathLine { x: Math.max(12, filigreeShape.width - 2); y: 2 }
                PathLine { x: Math.max(12, filigreeShape.width - 2); y: 11 }
                PathMove { x: 2; y: Math.max(12, filigreeShape.height - 11) }
                PathLine { x: 2; y: Math.max(12, filigreeShape.height - 2) }
                PathLine { x: 11; y: Math.max(12, filigreeShape.height - 2) }
                PathMove { x: Math.max(12, filigreeShape.width - 11); y: Math.max(12, filigreeShape.height - 2) }
                PathLine { x: Math.max(12, filigreeShape.width - 2); y: Math.max(12, filigreeShape.height - 2) }
                PathLine { x: Math.max(12, filigreeShape.width - 2); y: Math.max(12, filigreeShape.height - 11) }
            }
        }
    }
}
