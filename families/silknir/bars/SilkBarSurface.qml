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
import qs.modules.silknir.frame
import "SilkSegmentRegistry.js" as Registry

// Deep Wayland surface module for SiLKNiR top/bottom configurable bars + dedicated Overlay popup.
// Guarantees:
// - Bar PanelWindow: WlrLayer.Top, ExclusionMode.Ignore, exclusiveZone: 0, single Region mask strictly over segments
// - Popup PanelWindow: LazyLoader (mounted only while open), WlrLayer.Overlay, unmasked full-screen dismiss, 0 block when closed
// - Safe WlrKeyboardFocus.OnDemand only on active popup && !PolkitService.active (synchronous None on bar)
// - Single window-level HoverHandler to avoid Wayland mask-change hover loops
Scope {
    id: root

    required property string edge // "top" | "bottom"
    required property string namespace
    required property var surfaceIds
    required property Component rowContent
    property string align: edge === "top" ? "end" : "start" // "start" | "center" | "end"
    property int maxWidth: 1080
    property int barHeight: 540
    property int verticalOffset: 0
    property int edgeMarginVertical: SilkStyle.barEdgeMarginVertical
    property int edgeMarginHorizontal: SilkStyle.barEdgeMarginHorizontal

    readonly property bool isTop: root.edge === "top"
    readonly property string anchorKey: root.edge + ":" + root.align
    readonly property bool barsEnabled: SilkState.worn
        && SilkConfig.frameMode === "interactive"
        && (Config.options?.enabledPanels ?? []).includes("silknirBars")

    Variants {
        model: Quickshell.screens

        Scope {
            id: screenScope
            required property ShellScreen modelData

            readonly property string screenName: screenScope.modelData?.name ?? ""
            readonly property bool fullscreenSuppressed: screenScope.screenName.length > 0
                && GameMode.hasFullscreenOnOutput(screenScope.screenName)
            readonly property bool barActive: root.barsEnabled
                && !screenScope.fullscreenSuppressed
                && !GlobalStates.screenLocked
            readonly property bool isTargetScreen: (SilkState.targetScreen?.name ?? "") === screenScope.screenName
            readonly property bool barHasOpenCapsule: screenScope.barActive
                && screenScope.isTargetScreen
                && root.surfaceIds.includes(SilkState.openCapsule)
            readonly property bool hasWindowsHere: SilkState.hasWindowsOnOutput(screenScope.screenName)
            readonly property bool dodgeActive: SilkConfig.barOverlapMode === "dodge"
                && screenScope.hasWindowsHere
                && !NiriService.inOverview

            property bool _rebuilding: false
            property string _lastKey: root.anchorKey

            Connections {
                target: root
                function onAnchorKeyChanged(): void {
                    if (screenScope._lastKey === root.anchorKey) return
                    screenScope._lastKey = root.anchorKey
                    if (!screenScope.barActive) return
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

            onFullscreenSuppressedChanged: {
                if (screenScope.fullscreenSuppressed && screenScope.isTargetScreen
                        && root.surfaceIds.includes(SilkState.openCapsule)) {
                    SilkState.closeAll()
                }
            }

            readonly property var activeCapsule: barLoader.item?.openCapsuleItem ?? null
            readonly property bool popupOpen: screenScope.barHasOpenCapsule && screenScope.activeCapsule !== null
            property bool popupResident: screenScope.popupOpen

            onPopupOpenChanged: {
                if (screenScope.popupOpen) {
                    popupCloseGrace.stop()
                    screenScope.popupResident = true
                } else if (SilkStyle.panelCloseDuration > 0 && screenScope.popupResident) {
                    popupCloseGrace.restart()
                } else {
                    popupCloseGrace.stop()
                    screenScope.popupResident = false
                }
            }

            Timer {
                id: popupCloseGrace
                interval: SilkStyle.panelCloseDuration + 25
                repeat: false
                onTriggered: screenScope.popupResident = screenScope.popupOpen
            }

            LazyLoader {
                id: barLoader
                active: screenScope.barActive && !screenScope._rebuilding

                PanelWindow {
                    id: barWindow
                    screen: screenScope.modelData
                    color: "transparent"

                    WlrLayershell.namespace: root.namespace
                    WlrLayershell.layer: WlrLayer.Top
                    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                    exclusionMode: ExclusionMode.Ignore
                    exclusiveZone: 0

                    // Anchored without opposite edges; recreated cleanly on edge/align change.
                    anchors {
                        top: root.isTop
                        bottom: !root.isTop
                        left: root.align === "start"
                        right: root.align === "end"
                    }

                    margins {
                        top: 0
                        bottom: 0
                        left: root.align === "start" ? root.edgeMarginHorizontal : 0
                        right: root.align === "end" ? root.edgeMarginHorizontal : 0
                    }

                    implicitWidth: Math.min(root.maxWidth, Math.max(460, (screenScope.modelData?.width ?? 1280) - 80))
                    implicitHeight: 36 + root.edgeMarginVertical + SilkStyle.barContentInsetVertical + root.verticalOffset + 24

                    readonly property Item hitFrame: contentLoader.item?.barHitFrame ?? null
                    readonly property bool hasVisibleSegments: Boolean(contentLoader.item?.hasVisibleSegments ?? false)
                    readonly property var openCapsuleItem: contentLoader.item?.openCapsuleItem ?? null

                    property SurfaceBlurRegion blurRegion: SurfaceBlurRegion {
                        plate: barWindow.hitFrame
                        active: SilkStyle.compositorBlurWanted
                            && barWindow.hasVisibleSegments
                            && barRoot.chromeVisible
                            && SilkConfig.barStyle !== "capsules"
                            && SilkConfig.barStyle !== "hairline"
                    }
                    BackgroundEffect.blurRegion: CompositorService.blurRegions
                        && SilkStyle.compositorBlurWanted
                        && barWindow.blurRegion.active
                        ? barWindow.blurRegion : null

                    Connections {
                        target: screenScope
                        function onDodgeActiveChanged(): void {
                            if (!screenScope.dodgeActive) {
                                hideDelay.stop()
                                barRoot.edgeRevealed = false
                            }
                        }
                    }

                    Item { id: emptyMask; width: 0; height: 0 }

                    // Single stable Region (proven iNiR/arawato pattern): strictly covers segments or edge trigger.
                    mask: Region {
                        item: !barWindow.hasVisibleSegments
                            ? emptyMask
                            : (!barRoot.chromeVisible
                                ? edgeRevealStrip
                                : barWindow.hitFrame)
                        Region {
                            item: (barWindow.hasVisibleSegments && barRoot.chromeVisible && screenScope.dodgeActive)
                                ? edgeRevealBridge
                                : emptyMask
                        }
                    }

                    Item {
                        id: barRoot
                        anchors.fill: parent

                        property bool edgeRevealed: false
                        readonly property bool chromeVisible: !screenScope.dodgeActive
                            || screenScope.barHasOpenCapsule
                            || barRoot.edgeRevealed
                        readonly property real triggerWidth: Math.min(
                            barRoot.width,
                            Math.max(260, contentLoader.implicitWidth + SilkStyle.barContentInsetHorizontal * 2)
                        )
                        readonly property real effectiveVerticalMargin: root.edgeMarginVertical
                            + SilkStyle.barContentInsetVertical + root.verticalOffset

                        Timer {
                            id: hideDelay
                            interval: 450
                            repeat: false
                            onTriggered: {
                                if (!surfaceHover.hovered && !screenScope.barHasOpenCapsule)
                                    barRoot.edgeRevealed = false
                            }
                        }

                        HoverHandler {
                            id: surfaceHover
                            onHoveredChanged: {
                                if (!SilkState.worn || !screenScope.dodgeActive) return
                                if (surfaceHover.hovered) {
                                    hideDelay.stop()
                                    barRoot.edgeRevealed = true
                                } else if (!screenScope.barHasOpenCapsule) {
                                    hideDelay.restart()
                                }
                            }
                        }

                        function pointerWithin(targetItem: Item): bool {
                            if (!barRoot.chromeVisible || !surfaceHover.hovered || !targetItem || !targetItem.visible || targetItem.width <= 0)
                                return false
                            const p = surfaceHover.point.position
                            const local = targetItem.mapFromItem(barRoot, p.x, p.y)
                            return local.x >= 0 && local.x < targetItem.width
                                && local.y >= 0 && local.y < targetItem.height
                        }

                        Item {
                            id: edgeRevealStrip
                            anchors.top: root.isTop ? barRoot.top : undefined
                            anchors.bottom: !root.isTop ? barRoot.bottom : undefined
                            anchors.left: root.align === "start" ? barRoot.left : undefined
                            anchors.right: root.align === "end" ? barRoot.right : undefined
                            anchors.horizontalCenter: root.align === "center" ? barRoot.horizontalCenter : undefined
                            width: barRoot.triggerWidth
                            height: SilkStyle.edgeTriggerThickness
                        }

                        Item {
                            id: edgeRevealBridge
                            anchors.top: root.isTop ? barRoot.top : undefined
                            anchors.bottom: !root.isTop ? barRoot.bottom : undefined
                            anchors.left: root.align === "start" ? barRoot.left : undefined
                            anchors.right: root.align === "end" ? barRoot.right : undefined
                            anchors.horizontalCenter: root.align === "center" ? barRoot.horizontalCenter : undefined
                            width: barRoot.triggerWidth
                            height: barRoot.effectiveVerticalMargin + 40
                        }

                        Loader {
                            id: contentLoader
                            z: 10
                            active: true
                            opacity: barRoot.chromeVisible ? 1.0 : 0.0
                            visible: barRoot.chromeVisible || opacity > 0.01
                            anchors.top: root.isTop ? barRoot.top : undefined
                            anchors.topMargin: root.isTop ? barRoot.effectiveVerticalMargin : 0
                            anchors.bottom: !root.isTop ? barRoot.bottom : undefined
                            anchors.bottomMargin: !root.isTop ? barRoot.effectiveVerticalMargin : 0
                            anchors.left: root.align === "start" ? barRoot.left : undefined
                            anchors.leftMargin: root.align === "start" ? SilkStyle.barContentInsetHorizontal : 0
                            anchors.right: root.align === "end" ? barRoot.right : undefined
                            anchors.rightMargin: root.align === "end" ? SilkStyle.barContentInsetHorizontal : 0
                            anchors.horizontalCenter: root.align === "center" ? barRoot.horizontalCenter : undefined
                            sourceComponent: root.rowContent

                            Behavior on opacity {
                                enabled: SilkConfig.motionEffective
                                NumberAnimation {
                                    duration: SilkStyle.revealDuration
                                    easing.type: Easing.OutCubic
                                }
                            }
                        }

                        Binding {
                            target: contentLoader.item
                            property: "targetScreen"
                            value: screenScope.modelData
                            when: contentLoader.item !== null
                        }

                        Binding {
                            target: contentLoader.item
                            property: "barSurface"
                            value: barRoot
                            when: contentLoader.item !== null
                        }
                    }
                }
            }

            // Dedicated Overlay popup PanelWindow: unmasked full-screen input while open,
            // destroyed immediately when closed (0 ghost panels).
            LazyLoader {
                id: popupLoader
                active: screenScope.popupOpen

                PanelWindow {
                    id: popupWindow
                    screen: screenScope.modelData
                    color: "transparent"
                    exclusionMode: ExclusionMode.Ignore
                    exclusiveZone: 0

                    WlrLayershell.namespace: root.namespace + "-popup"
                    WlrLayershell.layer: WlrLayer.Overlay
                    WlrLayershell.keyboardFocus: (screenScope.popupOpen && !PolkitService.active)
                        ? WlrKeyboardFocus.OnDemand
                        : WlrKeyboardFocus.None

                    anchors {
                        top: true
                        bottom: true
                        left: true
                        right: true
                    }

                    Region { id: emptyPopupRegion }
                    mask: screenScope.popupOpen ? null : emptyPopupRegion

                    property var _cachedCap: screenScope.activeCapsule
                    property string _lastSurfaceId: screenScope.activeCapsule?.surfaceId ?? ""
                    Connections {
                        target: screenScope
                        function onActiveCapsuleChanged(): void {
                            if (screenScope.activeCapsule) {
                                const nextId = String(screenScope.activeCapsule.surfaceId ?? "")
                                const switched = popupWindow._lastSurfaceId.length > 0 && popupWindow._lastSurfaceId !== nextId
                                popupWindow._cachedCap = screenScope.activeCapsule
                                popupWindow._lastSurfaceId = nextId
                                if (switched && screenScope.popupOpen)
                                    popupMotion.pulse()
                            }
                        }
                    }

                    readonly property var barWin: barLoader.item
                    readonly property var cap: screenScope.activeCapsule ?? popupWindow._cachedCap
                    readonly property var spec: cap ? Registry.entryFor(cap.surfaceId) : null
                    readonly property real edgeOffset: root.edgeMarginVertical
                        + SilkStyle.barContentInsetVertical + root.verticalOffset + 36 + 8
                    readonly property real screenW: popupWindow.width > 0
                        ? popupWindow.width
                        : (screenScope.modelData?.width ?? 1280)
                    readonly property real minX: Math.max(SilkStyle.sideEdgeMargin, SilkStyle.reserveLeft)
                    readonly property real maxRightReserve: Math.max(SilkStyle.sideEdgeMargin, SilkStyle.reserveRight)
                    readonly property real cardWidth: Math.min(
                        popupWindow.cap?.openWidth ?? 324,
                        Math.max(240, popupWindow.screenW - popupWindow.minX - popupWindow.maxRightReserve)
                    )
                    readonly property real cardHeight: Math.min(
                        popupWindow.cap?.openHeight ?? 272,
                        Math.max(180, popupWindow.height - popupWindow.edgeOffset - 24)
                    )
                    readonly property real cardX: {
                        const bw = popupWindow.barWin
                        const c = popupWindow.cap
                        const sw = popupWindow.screenW
                        const cw = popupWindow.cardWidth
                        const lo = popupWindow.minX
                        const hi = Math.max(lo, sw - popupWindow.maxRightReserve - cw)
                        if (!bw || !c || !bw.contentItem)
                            return root.align === "start" ? lo : (root.align === "end" ? hi : Math.round((sw - cw) / 2))

                        // Touch reactive layout dependencies so cardX updates without timers
                        const bwW = bw.width > 0 ? bw.width : bw.implicitWidth
                        const _hfX = bw.hitFrame ? bw.hitFrame.x : 0
                        const _hfW = bw.hitFrame ? bw.hitFrame.width : 0
                        const _cX = c.x
                        const capW = c.width > 0 ? c.width : (c.closedWidth ?? 120)
                        void (_hfX + _hfW + _cX)

                        const barWinX = root.align === "start"
                            ? root.edgeMarginHorizontal
                            : (root.align === "end"
                                ? (sw - root.edgeMarginHorizontal - bwW)
                                : Math.round((sw - bwW) / 2))
                        const localPos = c.mapToItem(bw.contentItem, 0, 0)
                        const capsuleX = barWinX + localPos.x
                        const desiredX = Math.round(capsuleX + (capW - cw) / 2)
                        return Math.max(lo, Math.min(hi, desiredX))
                    }

                    Item {
                        id: popupRoot
                        anchors.fill: parent
                        focus: screenScope.popupOpen

                        SilkPanelMotion {
                            id: popupMotion
                            open: screenScope.popupOpen
                            direction: root.isTop ? "top" : "bottom"
                            animateOnMount: true
                        }

                        Component.onCompleted: if (screenScope.popupOpen) popupRoot.forceActiveFocus()

                        Keys.onEscapePressed: SilkState.closeAll()

                        Shortcut {
                            sequence: "Escape"
                            enabled: screenScope.popupOpen
                            onActivated: SilkState.closeAll()
                        }

                        // Outside click dismiss across full screen (Niri, Hyprland, Umbriel)
                        MouseArea {
                            anchors.fill: parent
                            enabled: screenScope.popupOpen
                            acceptedButtons: Qt.AllButtons
                            onClicked: SilkState.closeAll()
                        }

                        Item {
                            id: popupShell
                            x: popupWindow.cardX
                            anchors.top: root.isTop ? parent.top : undefined
                            anchors.topMargin: root.isTop ? popupWindow.edgeOffset : 0
                            anchors.bottom: !root.isTop ? parent.bottom : undefined
                            anchors.bottomMargin: !root.isTop ? popupWindow.edgeOffset : 0
                            width: popupWindow.cardWidth
                            height: popupWindow.cardHeight
                            opacity: popupMotion.cardOpacity

                            transform: [
                                Translate { x: popupMotion.offsetX; y: popupMotion.offsetY },
                                Scale {
                                    origin.x: popupShell.width / 2
                                    origin.y: root.isTop ? 0 : popupShell.height
                                    xScale: popupMotion.scaleX
                                    yScale: popupMotion.scaleY
                                }
                            ]

                            // Optional 2 px translucent halo around popup card (off in eco / lowPower)
                            Rectangle {
                                anchors.fill: popupCard
                                anchors.margins: -2
                                visible: SilkConfig.haloEffective
                                radius: popupCard.radius + 2
                                color: "transparent"
                                border.width: 2
                                border.color: SilkStyle.colorHaloActive
                            }

                            Rectangle {
                                id: popupCard
                                anchors.fill: parent
                                radius: SilkStyle.radiusPanel
                                color: SilkStyle.surfaceCardFill(SilkConfig.panelAlpha)
                                border.width: 1
                                border.color: SilkStyle.colorAmber
                                clip: true

                            SilkSurfaceEffect {
                                enabled: true
                                targetRadius: popupCard.radius
                                alphaPercent: SilkConfig.panelAlpha
                                accentActive: true
                                hovered: false
                            }

                            // Absorbs clicks inside popup card padding so they never hit the outside dismiss MouseArea
                            MouseArea {
                                anchors.fill: parent
                                acceptedButtons: Qt.AllButtons
                            }

                            // Compact Silksong header strip (top on top-bar, bottom on bottom-bar)
                            Item {
                                id: headerStrip
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: root.isTop ? parent.top : undefined
                                anchors.bottom: !root.isTop ? parent.bottom : undefined
                                height: 34

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: SilkStyle.spaceMedium
                                    anchors.rightMargin: SilkStyle.spaceSmall
                                    spacing: 8

                                    Text {
                                        visible: Boolean(popupWindow.spec?.icon)
                                        text: popupWindow.spec?.icon ?? ""
                                        font.family: SilkStyle.fontIcon
                                        font.pixelSize: SilkStyle.typeLabel
                                        color: SilkStyle.colorAmber
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: Translation.tr(popupWindow.spec?.label ?? "")
                                        elide: Text.ElideRight
                                        font.family: SilkStyle.fontDisplay
                                        font.pixelSize: SilkStyle.typeMeta
                                        font.weight: Font.DemiBold
                                        color: SilkStyle.colorSilk
                                    }

                                    Rectangle {
                                        implicitWidth: 24
                                        implicitHeight: 24
                                        radius: SilkStyle.radiusChip
                                        color: closeMouse.containsMouse ? SilkStyle.fillHover : "transparent"

                                        Text {
                                            anchors.centerIn: parent
                                            text: "close"
                                            font.family: SilkStyle.fontIcon
                                            font.pixelSize: SilkStyle.typeMeta
                                            color: closeMouse.containsMouse ? SilkStyle.colorAmber : SilkStyle.colorMute
                                        }

                                        MouseArea {
                                            id: closeMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: SilkState.closeAll()
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.leftMargin: SilkStyle.spaceMedium
                                anchors.rightMargin: SilkStyle.spaceMedium
                                anchors.top: root.isTop ? headerStrip.bottom : undefined
                                anchors.bottom: !root.isTop ? headerStrip.top : undefined
                                height: 1
                                color: SilkStyle.colorThread
                            }

                            Loader {
                                id: bodyLoader
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: root.isTop ? headerStrip.bottom : parent.top
                                anchors.bottom: root.isTop ? parent.bottom : headerStrip.top
                                anchors.leftMargin: SilkStyle.spaceMedium
                                anchors.rightMargin: SilkStyle.spaceMedium
                                anchors.topMargin: root.isTop ? SilkStyle.spaceSmall : SilkStyle.spaceMedium
                                anchors.bottomMargin: root.isTop ? SilkStyle.spaceMedium : SilkStyle.spaceSmall
                                active: Boolean(popupWindow.cap && popupWindow.cap.bodySource.toString().length > 0)
                                source: popupWindow.cap ? popupWindow.cap.bodySource : ""
                            }

                                Binding {
                                    target: bodyLoader.item
                                    property: "targetScreen"
                                    value: screenScope.modelData
                                    when: bodyLoader.item !== null
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
