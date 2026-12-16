pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.services.deferred
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.silknir.core
import qs.modules.silknir.frame

// Native Silksong session/power menu (1:1 visual translation of game_menu.png Crest menu).
// On-demand Exclusive Overlay with 2-step confirmation for destructive actions,
// SessionWarnings integration, full arrow/Enter/Esc navigation and zero blur.
Scope {
    id: root

    readonly property var actions: {
        const list = [
            { id: "lock", label: Translation.tr("Lock"), description: Translation.tr("Lock the current session immediately."), icon: "lock", destructive: false, confirm: false },
            { id: "suspend", label: Translation.tr("Suspend"), description: Translation.tr("Suspend the system to low-power sleep."), icon: "bedtime", destructive: false, confirm: false }
        ]
        if (Session.showHibernateAction) {
            list.push({ id: "hibernate", label: Translation.tr("Hibernate"), description: Translation.tr("Save session state to disk and power down."), icon: "ac_unit", destructive: false, confirm: false })
        }
        list.push(
            { id: "logout", label: Translation.tr("Log out"), description: Translation.tr("End the compositor session and return to login."), icon: "logout", destructive: true, confirm: true },
            { id: "taskManager", label: Translation.tr("Task manager"), description: Translation.tr("Inspect running processes and system resources."), icon: "monitoring", destructive: false, confirm: false },
            { id: "reboot", label: Translation.tr("Reboot"), description: Translation.tr("Restart the machine cleanly."), icon: "restart_alt", destructive: true, confirm: true },
            { id: "firmware", label: Translation.tr("Firmware"), description: Translation.tr("Reboot directly into UEFI/BIOS firmware setup."), icon: "memory", destructive: true, confirm: true },
            { id: "poweroff", label: Translation.tr("Power off"), description: Translation.tr("Shut down the system completely."), icon: "power_settings_new", destructive: true, confirm: true }
        )
        return list
    }

    property int selectedIndex: 0
    property string confirmActionId: ""
    readonly property int columnsCount: root.actions.length > 6 ? 4 : 3

    function closeSession(): void {
        root.confirmActionId = ""
        GlobalStates.sessionOpen = false
    }

    function executeAction(actionId: string): void {
        root.closeSession()
        if (actionId === "lock") Session.lock()
        else if (actionId === "suspend") Session.suspend()
        else if (actionId === "hibernate") Session.hibernate()
        else if (actionId === "logout") Session.logout()
        else if (actionId === "taskManager") Session.launchTaskManager()
        else if (actionId === "reboot") Session.reboot()
        else if (actionId === "firmware") Session.rebootToFirmware()
        else if (actionId === "poweroff") Session.poweroff()
    }

    function activateIndex(idx: int): void {
        if (idx < 0 || idx >= root.actions.length) return
        root.selectedIndex = idx
        const item = root.actions[idx]
        if (!item) return
        if (item.confirm && SilkConfig.sessionConfirm && root.confirmActionId !== item.id) {
            root.confirmActionId = item.id
            return
        }
        root.executeAction(item.id)
    }

    function hoverIndex(idx: int): void {
        if (idx < 0 || idx >= root.actions.length || root.selectedIndex === idx) return
        root.selectedIndex = idx
        const item = root.actions[idx]
        if (root.confirmActionId.length > 0 && item && root.confirmActionId !== item.id)
            root.confirmActionId = ""
    }

    function moveSelection(delta: int): void {
        const count = root.actions.length
        if (count <= 0) return
        root.confirmActionId = ""
        root.selectedIndex = ((root.selectedIndex + delta) % count + count) % count
    }

    function moveRow(rowDelta: int): void {
        const count = root.actions.length
        if (count <= 0) return
        root.confirmActionId = ""
        const next = root.selectedIndex + rowDelta * root.columnsCount
        if (next >= 0 && next < count) {
            root.selectedIndex = next
        } else if (rowDelta > 0) {
            root.selectedIndex = root.selectedIndex % root.columnsCount
        } else {
            const col = root.selectedIndex % root.columnsCount
            const lastRowStart = Math.floor((count - 1) / root.columnsCount) * root.columnsCount
            root.selectedIndex = Math.min(count - 1, lastRowStart + col)
        }
    }

    function handleEscape(): void {
        if (root.confirmActionId.length > 0) {
            root.confirmActionId = ""
            return
        }
        root.closeSession()
    }

    Component.onCompleted: {
        if (GlobalStates.sessionOpen)
            SessionWarnings.refresh()
    }

    Connections {
        target: SilkState.worn ? GlobalStates : null
        function onSessionOpenChanged(): void {
            if (GlobalStates.sessionOpen) {
                root.selectedIndex = 0
                root.confirmActionId = ""
                SessionWarnings.refresh()
            } else {
                root.confirmActionId = ""
            }
        }
        function onScreenLockedChanged(): void {
            if (GlobalStates.screenLocked && GlobalStates.sessionOpen)
                root.closeSession()
        }
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: screenScope
            required property ShellScreen modelData

            readonly property string screenName: screenScope.modelData?.name ?? ""
            readonly property bool isTargetScreen: {
                const screens = Quickshell.screens
                if (screens.length <= 1) return true
                const targetName = SilkState.targetScreen?.name ?? GlobalStates.focusedScreen?.name ?? ""
                if (targetName.length > 0 && targetName === screenScope.screenName) return true
                const hasMatch = targetName.length > 0 && screens.some(s => (s?.name ?? "") === targetName)
                return !hasMatch && screens[0] === screenScope.modelData
            }
            readonly property bool open: SilkState.worn
                && GlobalStates.sessionOpen
                && !GlobalStates.screenLocked
                && screenScope.isTargetScreen
            readonly property bool canGrabFocus: screenScope.open
                && !PolkitService.active
                && !GlobalStates.settingsNativeDialogOpen

            LazyLoader {
                active: screenScope.isTargetScreen

                PanelWindow {
                    id: sessionWin
                    screen: screenScope.modelData
                    color: "transparent"

                    WlrLayershell.namespace: "quickshell:silknir-session"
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
                        windows: [sessionWin]
                        active: false
                        onCleared: {
                            if (!focusGrab.active && screenScope.open)
                                root.closeSession()
                        }
                    }

                    Item {
                        id: sessionRoot
                        anchors.fill: parent
                        focus: screenScope.open
                        visible: screenScope.open

                        SilkPanelMotion {
                            id: sessionMotion
                            open: screenScope.open
                            direction: "center"
                        }

                        function grabRootFocus(): void {
                            sessionRoot.forceActiveFocus()
                            Qt.callLater(() => { if (screenScope.open) sessionRoot.forceActiveFocus() })
                        }

                        Component.onCompleted: { if (screenScope.open) sessionRoot.grabRootFocus() }

                        Connections {
                            target: screenScope
                            function onOpenChanged(): void { if (screenScope.open) sessionRoot.grabRootFocus() }
                        }

                        Shortcut {
                            sequence: "Escape"
                            enabled: screenScope.open
                            onActivated: root.handleEscape()
                        }

                        Keys.onPressed: event => {
                            if (!screenScope.open) return
                            if (event.key === Qt.Key_Escape) { root.handleEscape(); event.accepted = true }
                            else if (event.key === Qt.Key_Left || event.key === Qt.Key_H) { root.moveSelection(-1); event.accepted = true }
                            else if (event.key === Qt.Key_Right || event.key === Qt.Key_L) { root.moveSelection(1); event.accepted = true }
                            else if (event.key === Qt.Key_Up || event.key === Qt.Key_K) { root.moveRow(-1); event.accepted = true }
                            else if (event.key === Qt.Key_Down || event.key === Qt.Key_J) { root.moveRow(1); event.accepted = true }
                            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                                root.activateIndex(root.selectedIndex)
                                event.accepted = true
                            }
                        }

                        // Solid 72% void scrim + click-outside dismiss (zero blur)
                        Rectangle {
                            anchors.fill: parent
                            opacity: sessionMotion.scrimOpacity
                            color: ColorUtils.applyAlpha(SilkStyle.colorVoid, 0.72)

                            MouseArea {
                                anchors.fill: parent
                                enabled: screenScope.open
                                acceptedButtons: Qt.AllButtons
                                onPressed: root.closeSession()
                            }
                        }

                        // Ornate Crest-Menu frame translated 1:1 from game_menu.png
                        Item {
                            id: sessionShell
                            anchors.centerIn: parent
                            width: Math.min(880, Math.max(660, sessionRoot.width - SilkStyle.overlayMarginHorizontal * 2))
                            height: Math.min(476, Math.max(372, sessionRoot.height - SilkStyle.overlayMarginVertical * 2))
                            opacity: sessionMotion.cardOpacity
                            transform: [
                                Translate { x: sessionMotion.offsetX; y: sessionMotion.offsetY },
                                Scale {
                                    origin.x: sessionShell.width / 2
                                    origin.y: sessionShell.height / 2
                                    xScale: sessionMotion.scaleX
                                    yScale: sessionMotion.scaleY
                                }
                            ]

                            Rectangle {
                                visible: SilkConfig.haloEffective
                                anchors.fill: menuCard
                                anchors.margins: -2
                                radius: menuCard.radius + 2
                                color: "transparent"
                                border.width: 2
                                border.color: root.confirmActionId.length > 0
                                    ? ColorUtils.applyAlpha(SilkStyle.colorCrimson, 0.45)
                                    : SilkStyle.colorHaloIdle
                            }

                            Rectangle {
                                id: menuCard
                                anchors.fill: parent
                                anchors.margins: 12
                                radius: SilkStyle.radiusPanel
                                clip: true
                                color: SilkStyle.surfaceCardFill(Math.max(84, SilkConfig.panelAlpha))
                                border.width: 1
                                border.color: root.confirmActionId.length > 0
                                    ? ColorUtils.applyAlpha(SilkStyle.colorCrimson, 0.72)
                                    : SilkStyle.colorPanelBorder

                                SilkSurfaceEffect {
                                    targetRadius: menuCard.radius
                                    alphaPercent: Math.max(84, SilkConfig.panelAlpha)
                                    accentActive: root.confirmActionId.length > 0
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    acceptedButtons: Qt.AllButtons
                                    onPressed: mouse => { mouse.accepted = true }
                                }

                                SilkSessionView {
                                    anchors.fill: parent
                                    actions: root.actions
                                    columnsCount: root.columnsCount
                                    selectedIndex: root.selectedIndex
                                    confirmActionId: root.confirmActionId
                                    packageManagerRunning: SessionWarnings.packageManagerRunning
                                    downloadRunning: SessionWarnings.downloadRunning
                                    onCloseRequested: root.closeSession()
                                    onIndexHovered: idx => root.hoverIndex(idx)
                                    onIndexActivated: idx => root.activateIndex(idx)
                                    onConfirmCancelled: root.confirmActionId = ""
                                    onConfirmAccepted: actionId => root.executeAction(actionId)
                                }
                            }

                            SilkCorner {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                width: 104
                                height: 76
                                visible: sessionWin.visible && SilkConfig.frameShowCorners
                                opacity: SilkStyle.ornamentOpacity
                                strokeColor: root.confirmActionId.length > 0 ? SilkStyle.colorCrimson : SilkStyle.colorSilk
                            }
                            SilkCorner {
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                width: 104
                                height: 76
                                flipped: true
                                visible: sessionWin.visible && SilkConfig.frameShowCorners
                                opacity: SilkStyle.ornamentOpacity
                                strokeColor: root.confirmActionId.length > 0 ? SilkStyle.colorCrimson : SilkStyle.colorSilk
                            }

                            // Left & right centered vertical diamond side emblems (from game_menu.png)
                            Repeater {
                                model: [true, false]
                                Loader {
                                    required property bool modelData
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: modelData ? parent.left : undefined
                                    anchors.right: modelData ? undefined : parent.right
                                    width: 14
                                    height: 44
                                    active: sessionWin.visible
                                    sourceComponent: Shape {
                                        width: 14
                                        height: 44
                                        preferredRendererType: Shape.CurveRenderer
                                        ShapePath {
                                            strokeWidth: 1.2
                                            strokeColor: SilkStyle.colorSilk
                                            fillColor: SilkStyle.colorVoid
                                            PathSvg { path: "M7 2 L12 22 L7 42 L2 22 Z" }
                                        }
                                        ShapePath {
                                            strokeWidth: -1
                                            strokeColor: "transparent"
                                            fillColor: SilkStyle.colorSilk
                                            PathSvg { path: "M7 16 L10 22 L7 28 L4 22 Z" }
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
