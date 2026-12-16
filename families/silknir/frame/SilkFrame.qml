pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.silknir.core

// Silksong silk-thread frame overlay across every connected output.
// Modes:
// - hidden: LazyLoader inactive (0 Wayland windows)
// - ambient: WlrLayer.Bottom, exclusiveZone: 0, mask: Region {} (zero click capture or tile shift)
// - interactive: same non-intrusive frame, automatically suppressed on fullscreen outputs
Scope {
    id: root

    readonly property bool frameEnabled: SilkState.worn
        && SilkConfig.frameMode !== "hidden"
        && (Config.options?.enabledPanels ?? []).includes("silknirFrame")

    // Defer mapping slightly after GlobalStates.deferredPanelsReady so quickshell:silknir-frame
    // always maps AFTER shared Background.qml inside WlrLayer.Bottom (above wallpaper, below tiles).
    readonly property bool shouldMount: root.frameEnabled && GlobalStates.deferredPanelsReady
    property bool mapReady: false

    Timer {
        id: mapDelay
        interval: 350
        repeat: false
        onTriggered: if (root.shouldMount) root.mapReady = true
    }

    onShouldMountChanged: {
        if (root.shouldMount) {
            root.mapReady = false
            mapDelay.restart()
        } else {
            mapDelay.stop()
            root.mapReady = false
        }
    }

    Component.onCompleted: {
        if (root.shouldMount)
            mapDelay.restart()
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: screenScope
            required property ShellScreen modelData

            readonly property string screenName: screenScope.modelData?.name ?? ""
            readonly property bool fullscreenSuppressed: SilkConfig.frameMode === "interactive"
                && screenScope.screenName.length > 0
                && GameMode.hasFullscreenOnOutput(screenScope.screenName)
            readonly property bool suppressed: screenScope.fullscreenSuppressed
                || GlobalStates.screenLocked

            readonly property int activeWorkspaceIdx: {
                const list = NiriService.allWorkspaces ?? []
                const active = list.find(w => w && w.output === screenScope.screenName && w.is_active)
                    ?? list.find(w => w && w.is_focused)
                return active ? Number(active.idx ?? 0) : 0
            }

            readonly property color borderAccent: ColorUtils.mix(
                SilkStyle.colorPanelBorder,
                SilkStyle.workspaceAccent(screenScope.activeWorkspaceIdx),
                0.72
            )

            LazyLoader {
                active: root.frameEnabled && root.mapReady && !screenScope.suppressed

                PanelWindow {
                    screen: screenScope.modelData
                    visible: true
                    WlrLayershell.namespace: "quickshell:silknir-frame"
                    WlrLayershell.layer: WlrLayer.Bottom
                    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                    exclusionMode: ExclusionMode.Ignore
                    exclusiveZone: 0
                    color: "transparent"

                    anchors {
                        top: true
                        bottom: true
                        left: true
                        right: true
                    }

                    mask: Region {}

                    Item {
                        id: frameLayer
                        anchors.fill: parent

                        // Organic interlaced silk perimeter border spliced directly into SilkCorner arms
                        SilkFrameBorder {
                            id: threadBorder
                            visible: SilkConfig.frameShowBorder
                            anchors {
                                fill: parent
                                topMargin: SilkStyle.frameMarginVertical
                                bottomMargin: SilkStyle.frameMarginVertical
                                leftMargin: SilkStyle.frameMarginHorizontal
                                rightMargin: SilkStyle.frameMarginHorizontal
                            }
                            strokeColor: screenScope.borderAccent
                            haloColor: SilkStyle.colorHaloIdle
                            haloEnabled: frameLayer.visible && SilkConfig.frameShowBorder && SilkConfig.haloEffective
                            showCorners: SilkConfig.frameShowCorners

                            Behavior on strokeColor {
                                enabled: frameLayer.visible && SilkConfig.motionEffective
                                ColorAnimation {
                                    duration: SilkStyle.moveDuration
                                }
                            }
                        }

                        SilkCrest {
                            anchors.horizontalCenter: threadBorder.horizontalCenter
                            anchors.verticalCenter: threadBorder.top
                            visible: frameLayer.visible && SilkConfig.frameShowCrest
                            opacity: SilkStyle.ornamentOpacity
                            strokeColor: screenScope.borderAccent
                        }

                        SilkCorner {
                            anchors.top: threadBorder.top
                            anchors.topMargin: -16
                            anchors.left: threadBorder.left
                            anchors.leftMargin: -16
                            visible: frameLayer.visible && SilkConfig.frameShowCorners
                            showEndArrows: !SilkConfig.frameShowBorder
                            opacity: SilkStyle.ornamentOpacity
                            strokeColor: SilkStyle.colorSilk
                        }

                        SilkCorner {
                            anchors.bottom: threadBorder.bottom
                            anchors.bottomMargin: -16
                            anchors.right: threadBorder.right
                            anchors.rightMargin: -16
                            flipped: true
                            visible: frameLayer.visible && SilkConfig.frameShowCorners
                            showEndArrows: !SilkConfig.frameShowBorder
                            opacity: SilkStyle.ornamentOpacity
                            strokeColor: SilkStyle.colorSilk
                        }
                    }
                }
            }
        }
    }
}
