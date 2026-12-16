pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.silknir.core
import "SilkDockModel.js" as DockModel

// Native activatable SilkDock panel for SiLKNiR (default dockEnabled: false -> 0 cost when off).
// Multi-compositor portable across Niri, Umbriel and Hyprland via NiriService, AppSearch and TaskbarApps.
// Supports bottom/left/right placement, dodge/reserve/free overlap, SilkSurfaceEffect and quick context menu.
Scope {
    id: root

    readonly property bool dockWanted: SilkState.worn
        && SilkConfig.frameMode === "interactive"
        && SilkConfig.dockEnabled
        && (!SilkConfig.dockToggleMode || SilkState.dockOpen)
        && (Config.options?.enabledPanels ?? []).includes("silknirDock")
    // On-demand mode: Esc / outside click / activation close the dock (never reserves space or dodges).
    readonly property bool onDemand: SilkConfig.dockToggleMode
    readonly property bool canGrab: root.onDemand && SilkState.dockOpen
        && !PolkitService.active && !GlobalStates.settingsNativeDialogOpen
    readonly property string position: SilkConfig.dockPosition
    readonly property bool isVertical: root.position === "left" || root.position === "right"

    readonly property var dockModel: {
        void Config.revision
        const rawApps = Config.options?.apps?.pinned ?? []
        const rawPins = rawApps.length > 0 ? rawApps : (Config.options?.dock?.pinnedApps ?? [])
        return DockModel.buildModel(
            rawPins,
            NiriService.windows ?? [],
            w => AppSearch.resolveWindowIdentity(w),
            (hints, fb) => AppSearch.appIdentity(hints, fb)
        )
    }

    function closeAfterActivate(): void {
        if (root.onDemand && SilkConfig.dockCloseOnActivate)
            SilkState.closeDock(false)
    }

    function launchApp(data: var): void {
        if (!data) return
        root.closeAfterActivate()
        if (data.entry) {
            AppSearch.launchEntry(data.entry)
            return
        }
        const id = String(data.appId ?? "").trim()
        if (id.length > 0) NiriService.spawn([id])
    }

    function activateApp(data: var): void {
        if (!data) return
        const wins = data.windows ?? []
        if (wins.length > 0) {
            let nextIdx = 0
            for (let i = 0; i < wins.length; i++) {
                if (wins[i].is_focused) {
                    nextIdx = (i + 1) % wins.length
                    break
                }
            }
            NiriService.focusWindow(wins[nextIdx].id)
            root.closeAfterActivate()
            return
        }
        root.launchApp(data)
    }

    function closeAppWindow(data: var): void {
        const wins = data?.windows ?? []
        if (wins.length === 0) return
        const focused = wins.find(w => Boolean(w.is_focused)) ?? wins[0]
        if (focused && focused.id !== undefined)
            NiriService.closeWindow(focused.id)
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: screenScope
            required property ShellScreen modelData

            readonly property string screenName: screenScope.modelData?.name ?? ""
            readonly property bool suppressed: GlobalStates.screenLocked
                || (screenScope.screenName.length > 0 && GameMode.hasFullscreenOnOutput(screenScope.screenName))
            readonly property bool activeHere: root.dockWanted && !screenScope.suppressed
            readonly property bool hasWindowsHere: SilkState.hasWindowsOnOutput(screenScope.screenName)
            readonly property bool dodgeActive: SilkConfig.dockBehavior === "dodge"
                && screenScope.hasWindowsHere
                && !NiriService.inOverview

            property bool _rebuilding: false
            property string _lastPos: root.position

            Connections {
                target: root
                function onPositionChanged(): void {
                    if (screenScope._lastPos === root.position) return
                    screenScope._lastPos = root.position
                    if (!screenScope.activeHere) return
                    screenScope._rebuilding = true
                    rebuildTimer.restart()
                }
            }

            Timer {
                id: rebuildTimer
                interval: 24
                repeat: false
                onTriggered: screenScope._rebuilding = false
            }

            LazyLoader {
                active: screenScope.activeHere && !screenScope._rebuilding

                PanelWindow {
                    id: dockWin
                    screen: screenScope.modelData
                    color: "transparent"

                    WlrLayershell.namespace: "quickshell:silknir-dock"
                    WlrLayershell.layer: WlrLayer.Top
                    WlrLayershell.keyboardFocus: ((dockRoot.contextData !== null || root.canGrab) && !PolkitService.active)
                        ? WlrKeyboardFocus.OnDemand
                        : WlrKeyboardFocus.None
                    exclusionMode: ExclusionMode.Ignore
                    exclusiveZone: 0

                    anchors {
                        bottom: root.position === "bottom"
                        left: root.position === "left"
                        right: root.position === "right"
                    }

                    readonly property int edgeClearance: {
                        if (root.position === "bottom") {
                            // Lift above SilkBarBottom whenever it has segments on the bottom edge (any alignment).
                            return (SilkConfig.barBottomEnabled
                                && SilkConfig.bottomBarEdge === "bottom"
                                && SilkConfig.bottomSegments.length > 0)
                                ? (SilkStyle.reserveBottom + 2)
                                : SilkStyle.barEdgeMarginVertical
                        }
                        if (root.position === "left") {
                            return SilkConfig.tabEnabled
                                ? (SilkStyle.tabEdgeInset + SilkStyle.tabWidth + 10)
                                : SilkStyle.sideEdgeMargin
                        }
                        return SilkConfig.railEnabled
                            ? (SilkStyle.railEdgeInset + SilkStyle.railWidth + 10)
                            : SilkStyle.sideEdgeMargin
                    }
                    readonly property int thickness: SilkConfig.dockIconSize + 30
                    readonly property int menuAllowance: 148

                    implicitWidth: root.isVertical
                        ? (dockWin.edgeClearance + dockWin.thickness + dockWin.menuAllowance)
                        : Math.min((screenScope.modelData?.width ?? 1280) - 96, Math.max(260, dockPlate.width + 64))
                    implicitHeight: root.isVertical
                        ? Math.min((screenScope.modelData?.height ?? 768) - 96, Math.max(240, dockPlate.height + 64))
                        : (dockWin.edgeClearance + dockWin.thickness + dockWin.menuAllowance)

                    property SurfaceBlurRegion blurRegion: SurfaceBlurRegion {
                        plate: dockPlate
                        active: SilkStyle.compositorBlurWanted && dockRoot.chromeVisible
                    }
                    BackgroundEffect.blurRegion: CompositorService.blurRegions
                        && SilkStyle.compositorBlurWanted
                        && dockRoot.chromeVisible
                        ? dockWin.blurRegion : null

                    Region { id: triggerRegion; Region { item: edgeTrigger } }
                    Region { id: plateRegion; Region { item: dockPlate } }
                    Region {
                        id: revealedRegion
                        Region { item: edgeBridge }
                        Region { item: dockPlate }
                    }

                    mask: dockRoot.contextData !== null
                        ? null
                        : (!dockRoot.chromeVisible
                            ? triggerRegion
                            : (screenScope.dodgeActive ? revealedRegion : plateRegion))

                    readonly property bool wantsGrab: (dockRoot.contextData !== null
                        && !PolkitService.active
                        && !GlobalStates.settingsNativeDialogOpen) || root.canGrab
                    Timer {
                        id: delayedGrabTimer
                        repeat: false
                        interval: Math.max(120, Number(Config.options?.hacks?.arbitraryRaceConditionDelay ?? 120))
                        onTriggered: {
                            if (CompositorService.isHyprland && dockWin.wantsGrab)
                                focusGrab.active = true
                        }
                    }

                    Component.onCompleted: {
                        if (CompositorService.isHyprland && dockWin.wantsGrab)
                            delayedGrabTimer.restart()
                    }

                    onWantsGrabChanged: {
                        if (!dockWin.wantsGrab) {
                            delayedGrabTimer.stop()
                            focusGrab.active = false
                        } else if (CompositorService.isHyprland) {
                            delayedGrabTimer.restart()
                        }
                    }

                    CompositorFocusGrab {
                        id: focusGrab
                        windows: [dockWin]
                        active: false
                        onCleared: {
                            if (focusGrab.active) return
                            if (dockRoot.contextData !== null) dockRoot.contextData = null
                            if (root.canGrab) SilkState.closeDock(true)
                        }
                    }

                    Item {
                        id: dockRoot
                        anchors.fill: parent

                        property bool edgeRevealed: false
                        property var contextData: null
                        property string hoveredName: ""
                        readonly property bool chromeVisible: !screenScope.dodgeActive
                            || dockRoot.edgeRevealed
                            || dockRoot.contextData !== null

                        Connections {
                            target: screenScope
                            function onDodgeActiveChanged(): void {
                                if (!screenScope.dodgeActive) {
                                    hideTimer.stop()
                                    dockRoot.edgeRevealed = false
                                }
                            }
                        }

                        Timer {
                            id: hideTimer
                            interval: 450
                            repeat: false
                            onTriggered: {
                                if (!dockHover.hovered && dockRoot.contextData === null)
                                    dockRoot.edgeRevealed = false
                            }
                        }

                        Shortcut {
                            sequence: "Escape"
                            enabled: dockRoot.contextData !== null || root.onDemand
                            onActivated: {
                                if (dockRoot.contextData !== null) dockRoot.contextData = null
                                else SilkState.closeDock(false)
                            }
                        }

                        HoverHandler {
                            id: dockHover
                            onHoveredChanged: {
                                if (!SilkState.worn || !screenScope.dodgeActive) return
                                if (dockHover.hovered) {
                                    hideTimer.stop()
                                    dockRoot.edgeRevealed = true
                                } else if (dockRoot.contextData === null) {
                                    hideTimer.restart()
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: dockRoot.contextData !== null
                            acceptedButtons: Qt.AllButtons
                            onPressed: dockRoot.contextData = null
                        }

                        Item {
                            id: edgeTrigger
                            anchors.bottom: root.position === "bottom" ? parent.bottom : undefined
                            anchors.left: root.position === "left" ? parent.left : undefined
                            anchors.right: root.position === "right" ? parent.right : undefined
                            anchors.horizontalCenter: !root.isVertical ? parent.horizontalCenter : undefined
                            anchors.verticalCenter: root.isVertical ? parent.verticalCenter : undefined
                            width: root.isVertical ? SilkStyle.edgeTriggerThickness : Math.max(180, dockPlate.width)
                            height: root.isVertical ? Math.max(180, dockPlate.height) : SilkStyle.edgeTriggerThickness
                        }

                        Item {
                            id: edgeBridge
                            anchors.bottom: root.position === "bottom" ? parent.bottom : undefined
                            anchors.left: root.position === "left" ? parent.left : undefined
                            anchors.right: root.position === "right" ? parent.right : undefined
                            anchors.horizontalCenter: !root.isVertical ? parent.horizontalCenter : undefined
                            anchors.verticalCenter: root.isVertical ? parent.verticalCenter : undefined
                            width: root.isVertical ? (dockWin.edgeClearance + dockPlate.width + 6) : Math.max(180, dockPlate.width)
                            height: root.isVertical ? Math.max(180, dockPlate.height) : (dockWin.edgeClearance + dockPlate.height + 6)
                        }

                        Rectangle {
                            visible: dockRoot.chromeVisible && dockRoot.hoveredName.length > 0 && dockRoot.contextData === null
                            anchors.bottom: root.position === "bottom" ? dockPlate.top : undefined
                            anchors.bottomMargin: root.position === "bottom" ? 8 : 0
                            anchors.left: root.position === "left" ? dockPlate.right : undefined
                            anchors.leftMargin: root.position === "left" ? 8 : 0
                            anchors.right: root.position === "right" ? dockPlate.left : undefined
                            anchors.rightMargin: root.position === "right" ? 8 : 0
                            anchors.horizontalCenter: !root.isVertical ? dockPlate.horizontalCenter : undefined
                            anchors.verticalCenter: root.isVertical ? dockPlate.verticalCenter : undefined
                            implicitWidth: tipTxt.implicitWidth + 16
                            implicitHeight: 24
                            radius: SilkStyle.radiusChip
                            color: SilkStyle.colorPanelDefault
                            border.width: 1
                            border.color: SilkStyle.colorPanelBorder

                            Text {
                                id: tipTxt
                                anchors.centerIn: parent
                                text: dockRoot.hoveredName
                                font.family: SilkStyle.fontBody
                                font.pixelSize: SilkStyle.typeFootnote
                                color: SilkStyle.colorSilk
                            }
                        }

                        SilkDockMenu {
                            z: 30
                            itemData: dockRoot.contextData
                            anchors.bottom: root.position === "bottom" ? dockPlate.top : undefined
                            anchors.bottomMargin: root.position === "bottom" ? 10 : 0
                            anchors.left: root.position === "left" ? dockPlate.right : undefined
                            anchors.leftMargin: root.position === "left" ? 10 : 0
                            anchors.right: root.position === "right" ? dockPlate.left : undefined
                            anchors.rightMargin: root.position === "right" ? 10 : 0
                            anchors.horizontalCenter: !root.isVertical ? dockPlate.horizontalCenter : undefined
                            anchors.verticalCenter: root.isVertical ? dockPlate.verticalCenter : undefined
                            onLaunchRequested: data => {
                                root.launchApp(data)
                                dockRoot.contextData = null
                            }
                            onTogglePinRequested: data => {
                                if (data?.appId) TaskbarApps.togglePin(data.appId)
                                dockRoot.contextData = null
                            }
                            onCloseWindowRequested: data => {
                                root.closeAppWindow(data)
                                dockRoot.contextData = null
                            }
                        }

                        SilkPanelMotion {
                            id: dockMotion
                            open: dockRoot.chromeVisible
                            direction: root.position
                            distanceScale: 0.75
                            animateOnMount: root.onDemand
                        }

                        Rectangle {
                            visible: dockPlate.visible && SilkConfig.haloEffective
                            anchors.fill: dockPlate
                            anchors.margins: -2
                            radius: dockPlate.radius + 2
                            opacity: dockMotion.cardOpacity
                            color: "transparent"
                            border.width: 2
                            border.color: dockHover.hovered ? SilkStyle.colorHaloActive : SilkStyle.colorHaloIdle
                            transform: [
                                Translate { x: dockMotion.offsetX; y: dockMotion.offsetY },
                                Scale {
                                    origin.x: width / 2
                                    origin.y: height / 2
                                    xScale: dockMotion.scaleX
                                    yScale: dockMotion.scaleY
                                }
                            ]
                        }

                        Rectangle {
                            id: dockPlate
                            z: 10
                            opacity: dockMotion.cardOpacity
                            visible: dockRoot.chromeVisible || dockMotion.cardOpacity > 0.01
                            anchors.bottom: root.position === "bottom" ? parent.bottom : undefined
                            anchors.bottomMargin: root.position === "bottom" ? dockWin.edgeClearance : 0
                            anchors.left: root.position === "left" ? parent.left : undefined
                            anchors.leftMargin: root.position === "left" ? dockWin.edgeClearance : 0
                            anchors.right: root.position === "right" ? parent.right : undefined
                            anchors.rightMargin: root.position === "right" ? dockWin.edgeClearance : 0
                            anchors.horizontalCenter: !root.isVertical ? parent.horizontalCenter : undefined
                            anchors.verticalCenter: root.isVertical ? parent.verticalCenter : undefined
                            width: root.isVertical ? (SilkConfig.dockIconSize + 26) : (itemsGrid.implicitWidth + 16)
                            height: root.isVertical ? (itemsGrid.implicitHeight + 16) : (SilkConfig.dockIconSize + 26)
                            radius: SilkStyle.radiusPanel
                            clip: true
                            color: SilkStyle.surfaceCardFill(SilkConfig.panelAlpha)
                            border.width: 1
                            border.color: dockHover.hovered ? SilkStyle.colorSilk : SilkStyle.colorPanelBorder

                            transform: [
                                Translate { x: dockMotion.offsetX; y: dockMotion.offsetY },
                                Scale {
                                    origin.x: dockPlate.width / 2
                                    origin.y: dockPlate.height / 2
                                    xScale: dockMotion.scaleX
                                    yScale: dockMotion.scaleY
                                }
                            ]

                            SilkSurfaceEffect {
                                enabled: dockPlate.visible
                                targetRadius: dockPlate.radius
                                alphaPercent: SilkConfig.panelAlpha
                                hovered: dockHover.hovered
                            }

                            GridLayout {
                                id: itemsGrid
                                anchors.centerIn: parent
                                flow: root.isVertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
                                rows: root.isVertical ? -1 : 1
                                columns: root.isVertical ? 1 : -1
                                rowSpacing: 5
                                columnSpacing: 5

                                Rectangle {
                                    visible: root.dockModel.length === 0
                                    Layout.preferredWidth: SilkConfig.dockIconSize + 14
                                    Layout.preferredHeight: SilkConfig.dockIconSize + 14
                                    radius: SilkStyle.radiusTile
                                    color: emptyMa.containsMouse ? SilkStyle.fillHover : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: "apps"
                                        font.family: SilkStyle.fontIcon
                                        font.pixelSize: SilkStyle.typeTitle
                                        color: SilkStyle.colorAmber
                                    }

                                    MouseArea {
                                        id: emptyMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: SilkState.toggle("drawer")
                                    }
                                }

                                Repeater {
                                    model: root.dockModel
                                    delegate: Loader {
                                        id: entryLoader
                                        required property var modelData

                                        sourceComponent: entryLoader.modelData.kind === "sep" ? sepComp : appComp

                                        Component {
                                            id: sepComp
                                            Item {
                                                implicitWidth: root.isVertical ? (SilkConfig.dockIconSize + 6) : 7
                                                implicitHeight: root.isVertical ? 7 : (SilkConfig.dockIconSize + 6)
                                                Rectangle {
                                                    anchors.centerIn: parent
                                                    width: root.isVertical ? Math.max(16, SilkConfig.dockIconSize - 4) : 1
                                                    height: root.isVertical ? 1 : Math.max(16, SilkConfig.dockIconSize - 4)
                                                    color: SilkStyle.colorThread
                                                }
                                            }
                                        }

                                        Component {
                                            id: appComp
                                            SilkDockItem {
                                                itemData: entryLoader.modelData
                                                dockPosition: root.position
                                                iconSize: SilkConfig.dockIconSize
                                                onActivated: data => {
                                                    dockRoot.contextData = null
                                                    root.activateApp(data)
                                                }
                                                onMiddleTriggered: data => {
                                                    dockRoot.contextData = null
                                                    if (data.running) root.closeAppWindow(data)
                                                    else if (data.appId) TaskbarApps.togglePin(data.appId)
                                                }
                                                onContextRequested: (data, anchorItem) => {
                                                    dockRoot.contextData = (dockRoot.contextData && dockRoot.contextData.key === data.key) ? null : data
                                                }
                                                onHoverUpdated: (data, hov) => {
                                                    if (hov) dockRoot.hoveredName = String(data?.name ?? "")
                                                    else if (dockRoot.hoveredName === String(data?.name ?? "")) dockRoot.hoveredName = ""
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
