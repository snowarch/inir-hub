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

// Right-edge vertical workspace & open-apps circle rail for SiLKNiR.
// Multi-compositor portable via NiriService.{allWorkspaces, windows, switchToWorkspaceById, focusWindow}.
// Passive WlrKeyboardFocus.None by default; WlrKeyboardFocus.OnDemand strictly when SilkState.railFocused
// (via orbit/taskview/silknir toggle rail) && !PolkitService.active, releasing synchronously on close.
Scope {
    id: root

    readonly property bool railEnabled: SilkState.worn
        && SilkConfig.frameMode === "interactive"
        && SilkConfig.railEnabled
        && (Config.options?.enabledPanels ?? []).includes("silknirRail")

    Variants {
        model: Quickshell.screens

        Scope {
            id: screenScope
            required property ShellScreen modelData

            readonly property string screenName: screenScope.modelData?.name ?? ""
            readonly property bool fullscreenSuppressed: screenScope.screenName.length > 0
                && GameMode.hasFullscreenOnOutput(screenScope.screenName)
            readonly property bool railActive: root.railEnabled
                && !screenScope.fullscreenSuppressed
                && !GlobalStates.screenLocked
            readonly property bool isTargetScreen: (SilkState.targetScreen?.name ?? "") === screenScope.screenName
                || Quickshell.screens.length === 1
            readonly property bool railFocusedHere: screenScope.railActive
                && SilkState.railFocused
                && screenScope.isTargetScreen
            readonly property bool canGrabFocus: screenScope.railFocusedHere
                && !PolkitService.active
                && !GlobalStates.settingsNativeDialogOpen
            readonly property bool hasWindowsHere: SilkState.hasWindowsOnOutput(screenScope.screenName)
            readonly property bool dodgeActive: SilkConfig.barOverlapMode === "dodge"
                && screenScope.hasWindowsHere
                && !NiriService.inOverview

            readonly property var outputWorkspaces: {
                const all = NiriService.allWorkspaces ?? []
                if (all.length === 0) return []
                const byOutput = screenScope.screenName.length > 0
                    ? all.filter(w => w && w.output === screenScope.screenName)
                    : []
                const picked = byOutput.length > 0 ? byOutput : all
                return picked.slice().sort((a, b) => Number(a?.idx ?? 0) - Number(b?.idx ?? 0))
            }

            readonly property var allWindows: NiriService.windows ?? []

            function windowsForWorkspace(wsId: var): var {
                const list = screenScope.allWindows
                if (!list || list.length === 0) return []
                return list.filter(win => win && win.workspace_id === wsId).slice(0, 5)
            }

            function appBadge(win: var): string {
                const raw = String(win?.app_id ?? win?.title ?? "?").trim()
                if (raw.length === 0) return "?"
                const tail = raw.indexOf(".") >= 0 ? raw.split(".").pop() : raw
                return (tail.length > 0 ? tail : raw).charAt(0).toUpperCase()
            }

            onFullscreenSuppressedChanged: {
                if (screenScope.fullscreenSuppressed && screenScope.railFocusedHere)
                    SilkState.close("rail")
            }

            LazyLoader {
                active: screenScope.railActive

                PanelWindow {
                    id: railWin
                    screen: screenScope.modelData
                    color: "transparent"

                    WlrLayershell.namespace: "quickshell:silknir-rail"
                    WlrLayershell.layer: WlrLayer.Top
                    WlrLayershell.keyboardFocus: screenScope.canGrabFocus
                        ? WlrKeyboardFocus.OnDemand
                        : WlrKeyboardFocus.None
                    exclusionMode: ExclusionMode.Ignore
                    exclusiveZone: 0

                    readonly property int railHeight: Math.min(520, Math.max(240, (screenScope.modelData?.height ?? 768) - 180))

                    anchors {
                        top: true
                        right: true
                    }

                    margins {
                        top: Math.max(SilkStyle.frameMarginVertical, Math.round(((screenScope.modelData?.height ?? 768) - railWin.railHeight) / 2))
                        right: 0
                    }

                    implicitWidth: SilkStyle.railEdgeInset + SilkStyle.railWidth + 8
                    implicitHeight: railWin.railHeight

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
                        function onDodgeActiveChanged(): void {
                            if (!screenScope.dodgeActive) {
                                hideDelay.stop()
                                railRoot.edgeRevealed = false
                            }
                        }
                        function onCanGrabFocusChanged(): void {
                            if (!screenScope.canGrabFocus) {
                                delayedGrabTimer.stop()
                                focusGrab.active = false
                            } else if (CompositorService.isHyprland) {
                                delayedGrabTimer.restart()
                            }
                        }
                    }

                    Region { id: emptyRegion }
                    Region { id: edgeTriggerRegion; item: edgeRevealStrip }
                    Region { id: railRegion; item: railCard }
                    Region {
                        id: revealedRegion
                        Region { item: edgeRevealBridge }
                        Region { item: railCard }
                    }
                    mask: (!screenScope.railActive || screenScope.outputWorkspaces.length === 0)
                        ? emptyRegion
                        : (!railRoot.chromeVisible
                            ? edgeTriggerRegion
                            : (screenScope.dodgeActive ? revealedRegion : railRegion))

                    CompositorFocusGrab {
                        id: focusGrab
                        windows: [railWin]
                        active: false
                        onCleared: {
                            if (!focusGrab.active && screenScope.railFocusedHere)
                                SilkState.close("rail")
                        }
                    }

                    Item {
                        id: railRoot
                        anchors.fill: parent
                        focus: screenScope.railFocusedHere

                        property int selectedIdx: 0
                        property bool edgeRevealed: false
                        readonly property bool chromeVisible: !screenScope.dodgeActive
                            || screenScope.railFocusedHere
                            || railRoot.edgeRevealed

                        Timer {
                            id: hideDelay
                            interval: 450
                            repeat: false
                            onTriggered: {
                                if (!railHover.hovered && !screenScope.railFocusedHere)
                                    railRoot.edgeRevealed = false
                            }
                        }

                        HoverHandler {
                            id: railHover
                            onHoveredChanged: {
                                if (!SilkState.worn || !screenScope.dodgeActive) return
                                if (railHover.hovered) {
                                    hideDelay.stop()
                                    railRoot.edgeRevealed = true
                                } else if (!screenScope.railFocusedHere) {
                                    hideDelay.restart()
                                }
                            }
                        }

                        Item {
                            id: edgeRevealStrip
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: SilkStyle.edgeTriggerThickness
                            height: Math.max(96, railCard.height)
                        }

                        Item {
                            id: edgeRevealBridge
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: SilkStyle.railEdgeInset + SilkStyle.railWidth + 4
                            height: Math.max(104, railCard.height + 8)
                        }

                        function syncSelectedToActive(): void {
                            const list = screenScope.outputWorkspaces
                            const activePos = list.findIndex(w => w && (w.is_active || w.is_focused))
                            railRoot.selectedIdx = activePos >= 0 ? activePos : 0
                        }

                        function stepSelection(delta: int): void {
                            const count = screenScope.outputWorkspaces.length
                            if (count <= 0) return
                            railRoot.selectedIdx = ((railRoot.selectedIdx + delta) % count + count) % count
                        }

                        function activateSelected(): void {
                            const ws = screenScope.outputWorkspaces[railRoot.selectedIdx]
                            if (ws && ws.id !== undefined)
                                NiriService.switchToWorkspaceById(ws.id)
                            SilkState.close("rail")
                        }

                        Connections {
                            target: screenScope
                            function onRailFocusedHereChanged(): void {
                                if (screenScope.railFocusedHere) {
                                    railRoot.syncSelectedToActive()
                                    railRoot.forceActiveFocus()
                                }
                            }
                        }

                        Shortcut {
                            sequence: "Escape"
                            enabled: screenScope.railFocusedHere
                            onActivated: SilkState.close("rail")
                        }

                        Keys.onEscapePressed: SilkState.close("rail")
                        Keys.onUpPressed: railRoot.stepSelection(-1)
                        Keys.onDownPressed: railRoot.stepSelection(1)
                        Keys.onReturnPressed: railRoot.activateSelected()
                        Keys.onEnterPressed: railRoot.activateSelected()

                        Rectangle {
                            id: railCard
                            anchors.right: parent.right
                            anchors.rightMargin: SilkStyle.railEdgeInset
                            anchors.verticalCenter: parent.verticalCenter
                            opacity: railRoot.chromeVisible ? 1.0 : 0.0
                            visible: screenScope.outputWorkspaces.length > 0 && (railRoot.chromeVisible || opacity > 0.01)
                            width: SilkStyle.railWidth
                            height: Math.min(railRoot.height - 16, railCol.implicitHeight + 22)
                            radius: Math.round(SilkStyle.railWidth / 2)
                            color: SilkStyle.colorPanelDefault
                            border.width: 1
                            border.color: screenScope.railFocusedHere
                                ? SilkStyle.colorAmber
                                : SilkStyle.colorPanelBorder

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
                                visible: railCard.visible && SilkConfig.haloEffective
                                radius: railCard.radius + 2
                                color: "transparent"
                                border.width: 2
                                border.color: screenScope.railFocusedHere
                                    ? SilkStyle.colorHaloActive
                                    : SilkStyle.colorHaloIdle
                            }

                            Column {
                                id: railCol
                                anchors.centerIn: parent
                                spacing: 8

                                Repeater {
                                    model: screenScope.outputWorkspaces

                                    Column {
                                        id: wsGroup
                                        required property var modelData
                                        required property int index

                                        readonly property bool isActive: Boolean(wsGroup.modelData?.is_active || wsGroup.modelData?.is_focused)
                                        readonly property bool isUrgent: Boolean(wsGroup.modelData?.is_urgent)
                                        readonly property bool isKeySelected: screenScope.railFocusedHere && railRoot.selectedIdx === wsGroup.index
                                        readonly property color wsAccent: SilkStyle.workspaceAccent(Number(wsGroup.modelData?.idx ?? wsGroup.index))
                                        readonly property var wsWindows: wsGroup.isActive
                                            ? screenScope.windowsForWorkspace(wsGroup.modelData?.id)
                                            : []

                                        anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined
                                        spacing: 0

                                        // Workspace circle node (% 5 accent applied strictly on active node)
                                        Rectangle {
                                            id: wsNode
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            width: wsGroup.isActive ? 32 : 26
                                            height: wsGroup.isActive ? 32 : 26
                                            radius: width / 2
                                            color: wsGroup.isActive
                                                ? ColorUtils.applyAlpha(wsGroup.wsAccent, 0.34)
                                                : (wsMouse.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet)
                                            border.width: wsGroup.isKeySelected ? 2 : 1
                                            border.color: wsGroup.isKeySelected
                                                ? SilkStyle.colorAmber
                                                : (wsGroup.isUrgent
                                                    ? SilkStyle.colorCrimson
                                                    : (wsGroup.isActive ? wsGroup.wsAccent : SilkStyle.colorThread))

                                            Text {
                                                anchors.centerIn: parent
                                                text: String(wsGroup.modelData?.idx ?? (wsGroup.index + 1))
                                                font.family: SilkStyle.fontMono
                                                font.pixelSize: wsGroup.isActive ? SilkStyle.typeMeta : SilkStyle.typeFootnote
                                                font.weight: wsGroup.isActive ? Font.DemiBold : Font.Normal
                                                color: wsGroup.isActive ? SilkStyle.colorSilk : SilkStyle.colorBone
                                            }

                                            MouseArea {
                                                id: wsMouse
                                                anchors.fill: parent
                                                enabled: railRoot.chromeVisible
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    if (wsGroup.modelData?.id !== undefined)
                                                        NiriService.switchToWorkspaceById(wsGroup.modelData.id)
                                                }
                                            }
                                        }

                                        // Open windows on active workspace connected by silk threads
                                        Repeater {
                                            model: wsGroup.wsWindows

                                            Column {
                                                id: winItem
                                                required property var modelData
                                                anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined
                                                spacing: 0

                                                Rectangle {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    width: 1
                                                    height: 6
                                                    color: SilkStyle.colorThread
                                                }

                                                Rectangle {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    width: 22
                                                    height: 22
                                                    radius: 11
                                                    color: Boolean(winItem.modelData?.is_focused)
                                                        ? ColorUtils.applyAlpha(SilkStyle.colorAmber, 0.30)
                                                        : (winMouse.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet)
                                                    border.width: 1
                                                    border.color: Boolean(winItem.modelData?.is_urgent)
                                                        ? SilkStyle.colorCrimson
                                                        : (Boolean(winItem.modelData?.is_focused)
                                                            ? SilkStyle.colorAmber
                                                            : SilkStyle.colorThread)

                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: screenScope.appBadge(winItem.modelData)
                                                        font.family: SilkStyle.fontDisplay
                                                        font.pixelSize: SilkStyle.typeMicro
                                                        color: SilkStyle.colorSilk
                                                    }

                                                    MouseArea {
                                                        id: winMouse
                                                        anchors.fill: parent
                                                        enabled: railRoot.chromeVisible
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: {
                                                            if (winItem.modelData?.id !== undefined)
                                                                NiriService.focusWindow(winItem.modelData.id)
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
