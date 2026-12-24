import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// A pane in a family without panes of its own to lend: the compositor's blur or the shell's copy of the wallpaper, the
// family's colour over it, and its edge.
Item {
    id: root

    property color tint
    property string worn: "blur"
    property real radius: 0
    property string edge: ""
    readonly property string backend: !Appearance.effectsEnabled ? "off"
        : root.worn === "blur" && CompositorService.blurRegions && Appearance.compositorBlurActive ? "compositor" : "wallpaper"
    readonly property real effectiveRadius: Math.max(0, Math.min(root.radius, root.width / 2, root.height / 2))

    Loader {
        anchors.fill: parent
        active: root.visible && root.backend === "wallpaper" && root.worn !== "liquid" && root.width > 0 && root.height > 0
        sourceComponent: GlassBackground {
            radius: root.effectiveRadius
            followWindow: true
            forceBackdrop: true
            forceNeutralMaterial: true
            // Glass keeps the picture's shapes, blur only its colours.
            blurStrength: root.worn === "glass" ? 0.16 : 1
            saturationStrength: 0
            contrastStrength: 0
            brightnessStrength: 0
            fallbackColor: Qt.alpha(root.tint, 1)
            inirColor: fallbackColor
            overlayColor: "transparent"
            auroraTransparency: 1
        }
    }
    Rectangle {
        anchors.fill: parent
        visible: root.worn !== "liquid" || root.backend === "off"
        radius: root.effectiveRadius
        color: root.backend === "off" ? Qt.alpha(root.tint, 1) : root.tint
    }
    Loader {
        id: rim
        anchors.fill: parent
        source: root.edge
        Binding { target: rim.item; property: "radius"; value: root.effectiveRadius; when: rim.item !== null }
    }
}
