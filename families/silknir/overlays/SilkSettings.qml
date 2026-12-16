pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.silknir.core
import qs.modules.silknir.settings

// On-demand Exclusive settings overlay for SiLKNiR (SiLKNiR, Desktop & System tabs).
// Accessible via `inir silknir toggle settings` and `inir settings` (via SilkSettingsHost)
// in interactive, ambient and hidden modes; suppressed on lockscreen and Polkit.
Scope {
    id: root

    Variants {
        model: Quickshell.screens

        Scope {
            id: screenScope
            required property ShellScreen modelData

            readonly property string screenName: screenScope.modelData?.name ?? ""
            readonly property bool isTargetScreen: {
                const screens = Quickshell.screens
                if (screens.length <= 1) return true
                const targetName = SilkState.targetScreen?.name ?? ""
                if (targetName.length > 0 && targetName === screenScope.screenName) return true
                const hasMatch = targetName.length > 0 && screens.some(s => (s?.name ?? "") === targetName)
                return !hasMatch && screens[0] === screenScope.modelData
            }
            readonly property bool open: SilkState.worn
                && SilkState.settingsOpen
                && !GlobalStates.screenLocked
                && screenScope.isTargetScreen
            readonly property bool canGrabFocus: screenScope.open
                && !PolkitService.active
                && !GlobalStates.settingsNativeDialogOpen

            LazyLoader {
                active: screenScope.isTargetScreen

                PanelWindow {
                    id: settingsWin
                    screen: screenScope.modelData
                    color: "transparent"

                    property SurfaceBlurRegion blurRegion: SurfaceBlurRegion {
                        plate: settingsCard
                        active: SilkStyle.compositorBlurWanted && screenScope.open
                    }
                    BackgroundEffect.blurRegion: CompositorService.blurRegions && SilkStyle.compositorBlurWanted && screenScope.open
                        ? settingsWin.blurRegion : null

                    WlrLayershell.namespace: "quickshell:silknir-settings"
                    WlrLayershell.layer: WlrLayer.Overlay
                    WlrLayershell.keyboardFocus: screenScope.canGrabFocus
                        ? WlrKeyboardFocus.Exclusive
                        : WlrKeyboardFocus.None
                    exclusionMode: ExclusionMode.Ignore
                    exclusiveZone: 0

                    anchors { top: true; bottom: true; left: true; right: true }

                    Region { id: emptyRegion }
                    mask: screenScope.open ? null : emptyRegion

                    Timer {
                        id: delayedGrabTimer
                        repeat: false
                        interval: Math.max(120, Number(Config.options?.hacks?.arbitraryRaceConditionDelay ?? 120))
                        onTriggered: {
                            if (CompositorService.isHyprland && screenScope.canGrabFocus)
                                focusGrab.active = true
                        }
                    }

                    Component.onCompleted: {
                        if (CompositorService.isHyprland && screenScope.canGrabFocus)
                            delayedGrabTimer.restart()
                    }

                    Connections {
                        target: screenScope
                        function onCanGrabFocusChanged(): void {
                            if (!screenScope.canGrabFocus) {
                                delayedGrabTimer.stop()
                                focusGrab.active = false
                            } else if (CompositorService.isHyprland) {
                                delayedGrabTimer.restart()
                            }
                        }
                    }

                    CompositorFocusGrab {
                        id: focusGrab
                        windows: [settingsWin]
                        active: false
                        onCleared: {
                            if (!focusGrab.active && screenScope.open)
                                SilkState.close("settings")
                        }
                    }

                    Item {
                        id: settingsRoot
                        anchors.fill: parent
                        focus: screenScope.open
                        visible: screenScope.open

                        SilkPanelMotion {
                            id: settingsMotion
                            open: screenScope.open
                            direction: "center"
                        }

                        function grabRootFocus(): void {
                            settingsRoot.forceActiveFocus()
                            Qt.callLater(() => {
                                if (screenScope.open)
                                    settingsRoot.forceActiveFocus()
                            })
                        }

                        Component.onCompleted: {
                            if (screenScope.open)
                                settingsRoot.grabRootFocus()
                        }

                        Connections {
                            target: screenScope
                            function onOpenChanged(): void {
                                if (screenScope.open)
                                    settingsRoot.grabRootFocus()
                            }
                        }

                        Shortcut {
                            sequence: "Escape"
                            enabled: screenScope.open
                            onActivated: settingsView.handleEscape()
                        }

                        Keys.onEscapePressed: event => {
                            settingsView.handleEscape()
                            event.accepted = true
                        }

                        // Subtle modal scrim + click-outside dismiss
                        Rectangle {
                            anchors.fill: parent
                            opacity: settingsMotion.scrimOpacity
                            color: ColorUtils.applyAlpha(SilkStyle.colorVoid, 0.36)

                            MouseArea {
                                anchors.fill: parent
                                enabled: screenScope.open
                                acceptedButtons: Qt.AllButtons
                                onPressed: SilkState.close("settings")
                            }
                        }

                        // Dark-glass settings card bounded inside SilkFrame margins
                        Item {
                            id: settingsShell
                            anchors.centerIn: parent
                            width: Math.min(920, Math.max(620, settingsRoot.width - SilkStyle.overlayMarginHorizontal * 2))
                            height: Math.min(680, Math.max(420, settingsRoot.height - SilkStyle.overlayMarginVertical * 2))
                            opacity: settingsMotion.cardOpacity
                            transform: [
                                Translate { x: settingsMotion.offsetX; y: settingsMotion.offsetY },
                                Scale {
                                    origin.x: settingsShell.width / 2
                                    origin.y: settingsShell.height / 2
                                    xScale: settingsMotion.scaleX
                                    yScale: settingsMotion.scaleY
                                }
                            ]

                            Rectangle {
                                anchors.fill: settingsCard
                                anchors.margins: -2
                                visible: settingsCard.visible && SilkConfig.haloEffective
                                radius: settingsCard.radius + 2
                                color: "transparent"
                                border.width: 2
                                border.color: screenScope.open ? SilkStyle.colorHaloActive : SilkStyle.colorHaloIdle
                            }

                            Rectangle {
                                id: settingsCard
                                anchors.fill: parent
                                radius: SilkStyle.radiusPanel
                                clip: true
                                color: SilkStyle.surfaceCardFill(SilkConfig.panelAlpha)
                                border.width: 1
                                border.color: screenScope.open ? SilkStyle.colorAmber : SilkStyle.colorPanelBorder

                                SilkSurfaceEffect {
                                    targetRadius: settingsCard.radius
                                    alphaPercent: SilkConfig.panelAlpha
                                    accentActive: screenScope.open
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    acceptedButtons: Qt.AllButtons
                                    onPressed: mouse => { mouse.accepted = true }
                                }

                                SilkSettingsView {
                                    id: settingsView
                                    anchors.fill: parent
                                    onCloseRequested: SilkState.close("settings")
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
