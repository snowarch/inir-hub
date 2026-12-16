pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.silknir.core

// Left-edge compact vertical trigger tab for the SiLKNiR App Drawer.
// WlrLayer.Top, ExclusionMode.Ignore, exclusiveZone: 0, WlrKeyboardFocus.None.
// Dodges behind a thin physical-edge hover trigger when windows are open in barOverlapMode === "dodge".
Scope {
    id: root

    readonly property bool tabEnabled: SilkState.worn
        && SilkConfig.frameMode === "interactive"
        && SilkConfig.tabEnabled
        && (Config.options?.enabledPanels ?? []).includes("silknirRail")

    Variants {
        model: Quickshell.screens

        Scope {
            id: screenScope
            required property ShellScreen modelData

            readonly property string screenName: screenScope.modelData?.name ?? ""
            readonly property bool fullscreenSuppressed: screenScope.screenName.length > 0
                && GameMode.hasFullscreenOnOutput(screenScope.screenName)
            readonly property bool tabActive: root.tabEnabled
                && !screenScope.fullscreenSuppressed
                && !GlobalStates.screenLocked
            readonly property bool hasWindowsHere: SilkState.hasWindowsOnOutput(screenScope.screenName)
            readonly property bool dodgeActive: SilkConfig.barOverlapMode === "dodge"
                && screenScope.hasWindowsHere
                && !NiriService.inOverview

            LazyLoader {
                active: screenScope.tabActive

                PanelWindow {
                    screen: screenScope.modelData
                    color: "transparent"

                    WlrLayershell.namespace: "quickshell:silknir-tab"
                    WlrLayershell.layer: WlrLayer.Top
                    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                    exclusionMode: ExclusionMode.Ignore
                    exclusiveZone: 0

                    anchors {
                        left: true
                    }

                    margins {
                        left: 0
                    }

                    implicitWidth: SilkStyle.tabEdgeInset + SilkStyle.tabWidth + 8
                    implicitHeight: SilkStyle.tabHeight + 16

                    Connections {
                        target: screenScope
                        function onDodgeActiveChanged(): void {
                            if (!screenScope.dodgeActive) {
                                hideDelay.stop()
                                tabRoot.edgeRevealed = false
                            }
                        }
                    }

                    Region { id: emptyRegion }
                    Region { id: edgeTriggerRegion; item: edgeRevealStrip }
                    Region { id: tabRegion; item: tabCard }
                    Region {
                        id: revealedRegion
                        Region { item: edgeRevealBridge }
                        Region { item: tabCard }
                    }

                    mask: !screenScope.tabActive
                        ? emptyRegion
                        : (!tabRoot.chromeVisible
                            ? edgeTriggerRegion
                            : (screenScope.dodgeActive ? revealedRegion : tabRegion))

                    Item {
                        id: tabRoot
                        anchors.fill: parent

                        property bool edgeRevealed: false
                        readonly property bool chromeVisible: !screenScope.dodgeActive
                            || SilkState.drawerOpen
                            || tabRoot.edgeRevealed

                        Timer {
                            id: hideDelay
                            interval: 450
                            repeat: false
                            onTriggered: {
                                if (!tabHover.hovered && !SilkState.drawerOpen)
                                    tabRoot.edgeRevealed = false
                            }
                        }

                        HoverHandler {
                            id: tabHover
                            onHoveredChanged: {
                                if (!SilkState.worn || !screenScope.dodgeActive) return
                                if (tabHover.hovered) {
                                    hideDelay.stop()
                                    tabRoot.edgeRevealed = true
                                } else if (!SilkState.drawerOpen) {
                                    hideDelay.restart()
                                }
                            }
                        }

                        Item {
                            id: edgeRevealStrip
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            width: SilkStyle.edgeTriggerThickness
                            height: SilkStyle.tabHeight
                        }

                        Item {
                            id: edgeRevealBridge
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            width: SilkStyle.tabEdgeInset + SilkStyle.tabWidth + 4
                            height: SilkStyle.tabHeight + 8
                        }

                        Rectangle {
                            id: tabCard
                            anchors.left: parent.left
                            anchors.leftMargin: SilkStyle.tabEdgeInset
                            anchors.verticalCenter: parent.verticalCenter
                            width: SilkStyle.tabWidth
                            height: SilkStyle.tabHeight
                            radius: Math.round(SilkStyle.tabWidth / 2)
                            opacity: tabRoot.chromeVisible ? 1.0 : 0.0
                            visible: tabRoot.chromeVisible || opacity > 0.01
                            color: SilkStyle.colorPanelDefault
                            border.width: 1
                            border.color: SilkState.drawerOpen
                                ? SilkStyle.colorAmber
                                : (tabMouse.containsMouse ? SilkStyle.colorSilk : SilkStyle.colorPanelBorder)

                            Behavior on opacity {
                                enabled: SilkConfig.motionEffective
                                NumberAnimation {
                                    duration: SilkStyle.revealDuration
                                    easing.type: Easing.OutCubic
                                }
                            }

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: -2
                                visible: tabCard.visible && SilkConfig.haloEffective
                                radius: tabCard.radius + 2
                                color: "transparent"
                                border.width: 2
                                border.color: (SilkState.drawerOpen || tabMouse.containsMouse)
                                    ? SilkStyle.colorHaloActive
                                    : SilkStyle.colorHaloIdle
                            }

                            Column {
                                anchors.centerIn: parent
                                spacing: 7

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "apps"
                                    font.family: SilkStyle.fontIcon
                                    font.pixelSize: SilkStyle.typeLabel
                                    color: SilkState.drawerOpen ? SilkStyle.colorAmber : SilkStyle.colorSilk
                                }

                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 12
                                    height: 1
                                    color: SilkStyle.colorThread
                                }

                                // Bounded vertical label rotated -90 deg (matches concept #ov-tab, never overflows)
                                Item {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 16
                                    height: 82
                                    clip: true

                                    Text {
                                        anchors.centerIn: parent
                                        width: 82
                                        horizontalAlignment: Text.AlignHCenter
                                        rotation: -90
                                        text: Translation.tr("Apps")
                                        elide: Text.ElideRight
                                        font.family: SilkStyle.fontDisplay
                                        font.pixelSize: SilkStyle.typeMicro
                                        font.letterSpacing: 0.8
                                        color: SilkState.drawerOpen ? SilkStyle.colorSilk : SilkStyle.colorBone
                                    }
                                }
                            }

                            MouseArea {
                                id: tabMouse
                                anchors.fill: parent
                                enabled: tabRoot.chromeVisible
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    SilkState.toggle("drawer")
                                    if (SilkState.drawerOpen && screenScope.screenName.length > 0)
                                        SilkState.targetOutput = screenScope.screenName
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
