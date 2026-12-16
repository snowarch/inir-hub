pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// Opt-in surface effect layer for SiLKNiR panels, capsules, overlays and SilkDock.
// Cost model (Intel N100):
// - "solid" (default): all Loaders inactive -> 0 extra items, 0 FBO, 0 GPU cost.
// - "silkGlow": pure Rectangle translucent glow rim + specular highlight (0 FBO/shaders).
// - "crystal": pure Rectangle vertical sheen + top/bottom specular edges (pairs with compositor blurRegion).
// - "blurred" / "liquid": strictly opt-in Loader gated on !ecoEffective && !MemoryPressureService.over && visible,
//   reusing iNiR's shared single-pass LiquidGlass primitive (0 Qt5Compat, no offscreen mask FBO).
Item {
    id: root

    property bool enabled: true
    property real targetRadius: SilkStyle.radiusPanel
    property real alphaPercent: SilkConfig.panelAlpha
    property bool accentActive: false
    property bool hovered: false

    readonly property bool activeVisible: root.enabled && root.visible && width > 0 && height > 0
    readonly property bool shaderAllowed: root.activeVisible
        && SilkStyle.surfaceEffectUsesShader
        && !SilkConfig.ecoEffective
        && !MemoryPressureService.over

    anchors.fill: parent
    z: 0

    // Calculate output-space origin for LiquidGlass without timers
    readonly property var _win: root.shaderAllowed ? (root.QsWindow?.window ?? null) : null
    readonly property real _screenW: root._win?.screen?.width ?? Quickshell.screens[0]?.width ?? 1920
    readonly property real _screenH: root._win?.screen?.height ?? Quickshell.screens[0]?.height ?? 1080
    readonly property point _screenOrigin: {
        if (!root._win) return Qt.point(0, 0)
        void root.x; void root.y; void root.width; void root.height
        const a = root._win.anchors
        const m = root._win.margins
        const wx = !a ? 0 : (a.left ? (m?.left ?? 0) : (a.right ? root._screenW - root._win.width - (m?.right ?? 0) : (root._screenW - root._win.width) / 2))
        const wy = !a ? 0 : (a.top ? (m?.top ?? 0) : (a.bottom ? root._screenH - root._win.height - (m?.bottom ?? 0) : (root._screenH - root._win.height) / 2))
        const local = root.mapToItem(null, 0, 0)
        return Qt.point(wx + local.x, wy + local.y)
    }

    // Mode 1: silkGlow — pure Rectangle inner glow + specular rim (0 FBO/shaders)
    Loader {
        anchors.fill: parent
        active: root.activeVisible && SilkStyle.surfaceEffectIsGlow
        sourceComponent: Item {
            anchors.fill: parent

            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: Math.max(0, root.targetRadius - 1)
                color: "transparent"
                border.width: 2
                border.color: (root.accentActive || root.hovered) ? SilkStyle.colorGlowOuter : SilkStyle.colorGlowInner
            }

            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: Math.min(parent.width * 0.25, Math.max(8, root.targetRadius))
                anchors.rightMargin: Math.min(parent.width * 0.25, Math.max(8, root.targetRadius))
                height: 1
                color: SilkStyle.colorSpecularTop
            }

            Rectangle {
                anchors.fill: parent
                radius: root.targetRadius
                gradient: Gradient {
                    GradientStop { position: 0.0; color: SilkStyle.colorCrystalWashTop }
                    GradientStop { position: 0.42; color: SilkStyle.colorCrystalWashBottom }
                }
            }
        }
    }

    // Mode 2: crystal — translucent glass sheen + top/bottom specular reflection (0 FBO/shaders)
    Loader {
        anchors.fill: parent
        active: root.activeVisible && SilkStyle.surfaceEffectIsCrystal
        sourceComponent: Item {
            anchors.fill: parent

            Rectangle {
                anchors.fill: parent
                radius: root.targetRadius
                gradient: Gradient {
                    GradientStop { position: 0.0; color: SilkStyle.colorCrystalWashTop }
                    GradientStop { position: 0.55; color: SilkStyle.colorCrystalWashBottom }
                    GradientStop { position: 1.0; color: SilkStyle.colorSpecularBottom }
                }
            }

            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: Math.min(parent.width * 0.2, Math.max(6, root.targetRadius * 0.8))
                anchors.rightMargin: Math.min(parent.width * 0.2, Math.max(6, root.targetRadius * 0.8))
                height: 1
                color: SilkStyle.colorSpecularTop
            }

            Rectangle {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: Math.min(parent.width * 0.2, Math.max(6, root.targetRadius * 0.8))
                anchors.rightMargin: Math.min(parent.width * 0.2, Math.max(6, root.targetRadius * 0.8))
                height: 1
                color: SilkStyle.colorSpecularBottom
            }
        }
    }

    // Mode 3 & 4: blurred & liquid — opt-in single-pass shared LiquidGlass primitive (0 Qt5Compat)
    Loader {
        anchors.fill: parent
        active: root.shaderAllowed
        sourceComponent: LiquidGlass {
            anchors.fill: parent
            radius: root.targetRadius
            screenX: root._screenOrigin.x
            screenY: root._screenOrigin.y
            screenWidth: root._screenW
            screenHeight: root._screenH
            compositorBacked: SilkStyle.compositorBlurWanted
            light: SilkStyle.light
            tint: SilkStyle.colorPanelBase
            tintOpacity: SilkStyle.surfaceAlphaFor(root.alphaPercent)
            readable: true
            blur: SilkStyle.surfaceEffectIsBlurred
                ? (16 + 34 * SilkStyle.effectStrength)
                : (8 + 14 * SilkStyle.effectStrength)
            bevel: SilkStyle.surfaceEffectIsBlurred ? 24 : LiquidStyle.bevel
            depth: SilkStyle.surfaceEffectIsBlurred
                ? 0
                : (LiquidStyle.depth * (0.55 + 0.55 * SilkStyle.effectStrength))
            strength: SilkStyle.surfaceEffectIsBlurred
                ? 0
                : (LiquidStyle.strength * (0.60 + 0.50 * SilkStyle.effectStrength))
            dispersion: SilkStyle.surfaceEffectIsBlurred
                ? 0
                : (LiquidStyle.dispersion * SilkStyle.effectStrength)
            bulge: SilkStyle.surfaceEffectIsBlurred
                ? 0
                : (LiquidStyle.bulge * (0.60 + 0.50 * SilkStyle.effectStrength))
            rimStrength: SilkStyle.surfaceEffectIsBlurred
                ? (0.22 + 0.36 * SilkStyle.effectStrength)
                : (LiquidStyle.rim * (0.55 + 0.65 * SilkStyle.effectStrength))
            rimColor: SilkStyle.colorSpecularTop
        }
    }
}
