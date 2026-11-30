pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.frame

// Separate Material 3 bar selected by `bar.appearanceStyle === "m3"`.
// It replaces modules/ii/bar/Bar.qml entirely while active (see ShellIiPanelsImpl),
// so it deliberately registers no IPC target and no GlobalShortcut: "bar" is
// owned by shell.qml and the shortcuts by modules/ii/bar/Bar.qml. Toggling
// GlobalStates.barOpen through either still drives this bar.
Scope {
    id: bar
    property bool showBarBackground: Config.options.material.bar.m3.showBackground

    Variants {
        // For each monitor
        model: {
            const screens = Quickshell.screens;
            const list = Config.options.material.bar.screenList;
            const ready = screens.filter(screen => MaterialFrame.readyOn(screen?.name ?? ""));
            if (!list || list.length === 0)
                return ready;
            const matched = screens.filter(screen => {
                const screenName = screen?.name ?? "";
                return screenName.length > 0 && list.includes(screenName);
            });
            return matched.length > 0 ? matched.filter(screen => ready.includes(screen)) : ready;
        }
        LazyLoader {
            id: barLoader
            active: GlobalStates.barOpen && !GlobalStates.screenLocked
            required property ShellScreen modelData
            component: PanelWindow { // Bar window
                id: barRoot
                screen: barLoader.modelData

                Timer {
                    id: showBarTimer
                    interval: (Config?.options.material.bar.autoHide.showWhenPressingSuper.delay ?? 100)
                    repeat: false
                    onTriggered: {
                        barRoot.superShow = true
                    }
                }
                Connections {
                    target: GlobalStates
                    function onSuperDownChanged() {
                        if (!Config?.options.material.bar.autoHide.showWhenPressingSuper.enable) return;
                        if (GlobalStates.superDown) showBarTimer.restart();
                        else {
                            showBarTimer.stop();
                            barRoot.superShow = false;
                        }
                    }
                }
                property bool superShow: false
                readonly property bool autoHideEnabled: Config.options?.material?.bar?.autoHide?.enable ?? false
                readonly property bool pushWindowsWhenShown: Config.options?.material?.bar?.autoHide?.pushWindows ?? false
                readonly property bool overviewOwnsEdge: GlobalStates.overviewOpen
                    || (CompositorService.isNiri && NiriService.inOverview)
                readonly property string outputName: barRoot.screen?.name ?? ""
                readonly property bool framed: MaterialFrame.active
                readonly property real framedDepth: Math.max(0, barContent.height
                    + (Config.options.material.bar.bottom ? barContent.anchors.bottomMargin : barContent.anchors.topMargin))
                readonly property var framedBodies: barRoot.framed && MaterialFrame.groupedBar
                    ? barContent.framedSections.map(section => ({
                        edge: MaterialFrame.barEdge,
                        center: Config.options.material.bar.bottom
                            ? barRoot.width - (barContent.x + section.x + section.width / 2)
                            : barContent.x + section.x + section.width / 2,
                        span: section.width + 2 * Appearance.sizes.spacingSmall,
                        depth: barRoot.framedDepth, corner: true
                    })) : []
                readonly property real framedReserve: !autoHideEnabled || (pushWindowsWhenShown && reservationActive)
                    ? barContent.height : 0
                readonly property real layerGap: framed ? 0 : Config.options.material.bar.m3.cornerStyle === 3
                    ? Config.options.material.bar.m3.gapsOut : 0
                readonly property real shownExclusiveZone: Appearance.sizes.baseBarHeight
                    + (Config.options.material.bar.m3.cornerStyle === 1 ? Config.options.material.bar.m3.gapsOut : 0)
                    + (Config.options.material.bar.m3.cornerStyle === 2 ? -6 : 0)
                // Keep Organic's exterior field inside the layer-shell buffer,
                // while leaving shownExclusiveZone and the input mask untouched.
                readonly property real organicAuraAllowance:
                    (Config.options?.material?.bar?.visualizer?.enable ?? false)
                        && (Config.options?.material?.bar?.visualizer?.type ?? "bars") === "organic"
                        && (Config.options?.material?.bar?.visualizer?.organicFit ?? "auto") === "aura"
                    ? Math.ceil(Appearance.sizes.barHeight * 1.75) : 0
                property bool contextMenuHold: false
                property bool leftSidebarHold: false
                property bool rightSidebarHold: false
                property bool mediaControlsHold: false
                property bool controlPanelHold: false
                readonly property bool interactionHold: contextMenuHold || leftSidebarHold
                    || rightSidebarHold || mediaControlsHold || controlPanelHold
                readonly property bool pointerShow: !overviewOwnsEdge && hoverRegion.containsMouse
                property bool mustShow: pointerShow || superShow || ShellEditSession.active || interactionHold
                property bool reservationActive: false
                exclusionMode: ExclusionMode.Ignore
                exclusiveZone: framed ? -1 : GlobalStates.widgetEditMode ? 0 : !autoHideEnabled ? shownExclusiveZone
                    : (pushWindowsWhenShown && reservationActive ? shownExclusiveZone : 0)
                WlrLayershell.namespace: "quickshell:bar"
                WlrLayershell.keyboardFocus: barContent.editDragging ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
                // Upstream raised the bar to Overlay only while a Hyprland
                // special workspace sat over a fullscreen window. Niri has no
                // special workspace, so the bar stays on Top and fullscreen
                // windows cover it, which is what iNiR's own bar does too.
                WlrLayershell.layer: WlrLayer.Top
                implicitHeight: Appearance.sizes.barHeight + Appearance.rounding.screenRounding
                    + (barRoot.autoHideEnabled ? barRoot.layerGap : 0)
                    + barRoot.organicAuraAllowance
                // When Overlay-layer, bar shares a layer with the screen-corner click zones (ScreenCorners.qml)
                // and same-layer overlap is resolved by stacking, not layer priority - bar was winning and
                // swallowing the tiny corner-open hit rects. Carve them out of the bar's own mask so clicks
                // reach the corners underneath. Only relevant on the edge the bar and corners share.
                // The corner-open cutout only mattered while the bar was raised
                // to Overlay and shared a layer with the screen-corner click
                // zones. On Top layer the corners are already above it.
                property int cornerOpenCutHeight: autoHideEnabled
                    ? Math.max(1, Config.options?.material?.bar?.autoHide?.hoverRegionWidth ?? 2) + layerGap : 0
                mask: Region {
                    item: hoverMaskRegion
                    // Keep a fixed screen-edge hit strip while barContent is
                    // translated off-screen. Anchoring the only hit region to
                    // the moving bar made M3 hide correctly but unable to reveal
                    // reliably on some layer-shell/compositor combinations.
                    Region {
                        item: autoHideEdgeRegion
                    }
                    Region {
                        intersection: Intersection.Subtract
                        x: 0
                        y: Config.options.material.bar.bottom ? (barRoot.height - barRoot.cornerOpenCutHeight) : 0
                        width: barRoot.edgeCornerReserve(true)
                        height: barRoot.cornerOpenCutHeight
                    }
                    Region {
                        intersection: Intersection.Subtract
                        x: barRoot.width - barRoot.edgeCornerReserve(false)
                        y: Config.options.material.bar.bottom ? (barRoot.height - barRoot.cornerOpenCutHeight) : 0
                        width: barRoot.edgeCornerReserve(false)
                        height: barRoot.cornerOpenCutHeight
                    }
                }
                color: "transparent"
                readonly property bool nativeBlurActive: !framed && showBarBackground
                    && Appearance.useCompositorBlur("bar", Appearance.blurTopology.islandsUnion)
                    && !Appearance.gameModeMinimal
                property Region nativeBlurRegion: Region {
                    SurfaceBlurRegion {
                        plate: barContent.blurItems[0] ?? null
                        active: barRoot.nativeBlurActive && (plate?.color.a ?? 0) > 0
                    }
                    SurfaceBlurRegion {
                        plate: barContent.blurItems[1] ?? null
                        active: barRoot.nativeBlurActive && (plate?.color.a ?? 0) > 0
                    }
                    CornerBlurRegion {
                        plate: leftPillCorner
                        active: barRoot.nativeBlurActive && leftPillCorner.visible
                    }
                    CornerBlurRegion {
                        plate: rightPillCorner
                        active: barRoot.nativeBlurActive && rightPillCorner.visible
                    }
                    CornerBlurRegion {
                        plate: roundDecorators.item?.leftPlate ?? null
                        active: barRoot.nativeBlurActive && roundDecorators.active
                    }
                    CornerBlurRegion {
                        plate: roundDecorators.item?.rightPlate ?? null
                        active: barRoot.nativeBlurActive && roundDecorators.active
                    }
                    SurfaceBlurRegion {
                        plate: barContent.blurItems[2] ?? null
                        active: barRoot.nativeBlurActive && (plate?.color.a ?? 0) > 0
                    }
                }
                BackgroundEffect.blurRegion: CompositorService.blurRegions && nativeBlurActive ? nativeBlurRegion : null

                function edgeCornerName(left: bool): string {
                    const bottom = Config.options?.material?.bar?.bottom ?? false
                    return bottom ? (left ? "bottomLeft" : "bottomRight")
                        : (left ? "topLeft" : "topRight")
                }

                function edgeCornerReserve(left: bool): real {
                    if (!autoHideEnabled)
                        return 0
                    const corner = edgeCornerName(left)
                    let reserve = 0
                    if (CompositorService.isNiri && NiriService.isOverviewHotCornerActive(outputName, corner))
                        reserve = Math.max(reserve, 12)
                    const orbitEnabled = CompositorService.isNiri
                        && (Config.options?.panelFamily ?? "ii") === "ii"
                        && (Config.options?.orbit?.enable ?? true)
                        && (Config.options?.orbit?.hotCornerEnable ?? true)
                    if (orbitEnabled && String(Config.options?.orbit?.hotCorner ?? "topRight") === corner)
                        reserve = Math.max(reserve, Config.options?.orbit?.hotCornerSize ?? 12)
                    const sidebarCornerEnabled = Config.options?.cornerOpen?.enable ?? false
                    const sidebarCornerBottom = Config.options?.cornerOpen?.bottom ?? false
                    if (sidebarCornerEnabled && sidebarCornerBottom === (Config.options?.material?.bar?.bottom ?? false))
                        reserve = Math.max(reserve, Config.options?.cornerOpen?.cornerRegionWidth ?? 20)
                    return reserve
                }

                function syncReservation(): void {
                    reservationShowTimer.stop()
                    reservationHideTimer.stop()
                    if (!autoHideEnabled || !pushWindowsWhenShown) {
                        reservationActive = false
                        return
                    }
                    if (interactionHold) {
                        reservationActive = true
                        return
                    }
                    if (pointerShow)
                        reservationShowTimer.restart()
                    else if (reservationActive)
                        reservationHideTimer.restart()
                }

                onPointerShowChanged: syncReservation()
                onInteractionHoldChanged: syncReservation()
                onAutoHideEnabledChanged: syncReservation()
                onPushWindowsWhenShownChanged: syncReservation()
                Component.onCompleted: {
                    syncReservation()
                    if (framed) MaterialFrame.register("bars", outputName, barRoot)
                }
                Component.onDestruction: MaterialFrame.unregister("bars", outputName, barRoot)

                Timer {
                    id: reservationShowTimer
                    interval: Appearance.animationsEnabled ? Appearance.animation.elementMoveEnter.duration : 1
                    onTriggered: {
                        if (barRoot.autoHideEnabled && barRoot.pushWindowsWhenShown
                                && (barRoot.pointerShow || barRoot.interactionHold))
                            barRoot.reservationActive = true
                    }
                }

                Timer {
                    id: reservationHideTimer
                    interval: Appearance.animationsEnabled ? Appearance.animation.elementMoveEnter.duration : 1
                    onTriggered: {
                        if (!barRoot.pointerShow && !barRoot.interactionHold)
                            barRoot.reservationActive = false
                    }
                }

                Connections {
                    target: GlobalStates
                    function onActiveContextMenuCountChanged(): void {
                        if (GlobalStates.activeContextMenuCount <= 0)
                            barRoot.contextMenuHold = false
                        else if (barRoot.pointerShow)
                            barRoot.contextMenuHold = true
                    }
                    function onSidebarLeftOpenChanged(): void {
                        if (!GlobalStates.sidebarLeftOpen)
                            barRoot.leftSidebarHold = false
                        else if (barRoot.pointerShow
                                && GlobalStates.sidebarLeftPresentationOutput === barRoot.outputName)
                            barRoot.leftSidebarHold = true
                    }
                    function onSidebarRightOpenChanged(): void {
                        if (!GlobalStates.sidebarRightOpen)
                            barRoot.rightSidebarHold = false
                        else if (barRoot.pointerShow
                                && GlobalStates.sidebarRightPresentationOutput === barRoot.outputName)
                            barRoot.rightSidebarHold = true
                    }
                    function onMediaControlsOpenChanged(): void {
                        if (!GlobalStates.mediaControlsOpen)
                            barRoot.mediaControlsHold = false
                        else if (barRoot.pointerShow)
                            barRoot.mediaControlsHold = true
                    }
                    function onControlPanelOpenChanged(): void {
                        if (!GlobalStates.controlPanelOpen)
                            barRoot.controlPanelHold = false
                        else if (barRoot.pointerShow)
                            barRoot.controlPanelHold = true
                    }
                }

                Item {
                    id: autoHideEdgeRegion
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: !Config.options.material.bar.bottom ? parent.top : undefined
                        bottom: Config.options.material.bar.bottom ? parent.bottom : undefined
                    }
                    height: barRoot.autoHideEnabled
                        ? Math.max(1, Config.options?.material?.bar?.autoHide?.hoverRegionWidth ?? 2) + barRoot.layerGap : 0
                }

                // Positioning
                anchors {
                    top: !Config.options.material.bar.bottom
                    bottom: Config.options.material.bar.bottom
                    left: true
                    right: true
                }

                margins {
                    top: barRoot.anchors.top && !barRoot.autoHideEnabled
                        ? barRoot.layerGap : 0
                    right: (Config.options.interactions.deadPixelWorkaround.enable && barRoot.anchors.right) ? -1 : 0
                    bottom: barRoot.anchors.bottom
                        ? ((Config.options.interactions.deadPixelWorkaround.enable ? -1 : 0)
                            + (!barRoot.autoHideEnabled ? barRoot.layerGap : 0))
                        : 0
                }

                MouseArea  {
                    id: hoverRegion
                    hoverEnabled: true
                    anchors {
                        fill: parent
                        rightMargin: (Config.options.interactions.deadPixelWorkaround.enable && barRoot.anchors.right) * 1
                        bottomMargin: (Config.options.interactions.deadPixelWorkaround.enable && barRoot.anchors.bottom) * 1
                    }

                    Item {
                        id: hoverMaskRegion
                        anchors {
                            fill: barContent
                            topMargin: -Config.options.material.bar.autoHide.hoverRegionWidth
                            bottomMargin: -Config.options.material.bar.autoHide.hoverRegionWidth
                        }
                    }

                    RoundCorner {
                        id: leftPillCorner
                        visible: !barRoot.framed && barContent.centerOnly && showBarBackground && Config.options.material.bar.m3.cornerStyle === 0
                        x: barContent.centerPillX - implicitSize
                        implicitSize: Appearance.rounding.screenRounding
                        color: barContent.glassFill
                        corner: RoundCorner.CornerEnum.TopRight

                        states: State {
                            name: "bottom"
                            when: Config.options.material.bar.bottom
                            AnchorChanges {
                                target: leftPillCorner
                                anchors.top: undefined
                                anchors.bottom: barContent.bottom
                            }
                            PropertyChanges {
                                target: leftPillCorner
                                corner: RoundCorner.CornerEnum.BottomRight
                            }
                        }
                        AnchorChanges {
                            target: leftPillCorner
                            anchors.top: barContent.top
                            anchors.bottom: undefined
                        }
                    }

                    BarContent {
                        id: barContent
                        framed: barRoot.framed
                        nativeBlurActive: barRoot.nativeBlurActive

                        implicitHeight: Appearance.sizes.barHeight
                        anchors {
                            right: parent.right
                            left: parent.left
                            top: parent.top
                            bottom: undefined
                            // Arranging: the whole surface, corners included, goes over its edge (kept, never rebuilt).
                            topMargin: DesktopEditStage.receding ? -barRoot.implicitHeight
                                : barRoot.autoHideEnabled
                                ? (!mustShow ? -Appearance.sizes.barHeight : barRoot.layerGap)
                                : 0
                            bottomMargin: (Config.options.interactions.deadPixelWorkaround.enable && barRoot.anchors.bottom) * -1
                            leftMargin: barRoot.framed ? MaterialFrame.band : 0
                            rightMargin: barRoot.framed ? MaterialFrame.band
                                : (Config.options.interactions.deadPixelWorkaround.enable && barRoot.anchors.right) * -1
                        }
                        Behavior on anchors.topMargin {
                            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                        }
                        Behavior on anchors.bottomMargin {
                            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                        }

                        states: State {
                            name: "bottom"
                            when: Config.options.material.bar.bottom
                            AnchorChanges {
                                target: barContent
                                anchors {
                                    right: parent.right
                                    left: parent.left
                                    top: undefined
                                    bottom: parent.bottom
                                }
                            }
                            PropertyChanges {
                                target: barContent
                                anchors.topMargin: 0
                                anchors.bottomMargin: DesktopEditStage.receding ? -barRoot.implicitHeight
                                    : barRoot.autoHideEnabled
                                    ? (!mustShow ? -Appearance.sizes.barHeight : barRoot.layerGap)
                                    : 0
                            }
                        }
                    }

                    RoundCorner {
                        id: rightPillCorner
                        visible: !barRoot.framed && barContent.centerOnly && showBarBackground && Config.options.material.bar.m3.cornerStyle === 0
                        x: barContent.centerPillX + barContent.centerPillWidth
                        implicitSize: Appearance.rounding.screenRounding
                        color: barContent.glassFill
                        corner: RoundCorner.CornerEnum.TopLeft

                        states: State {
                            name: "bottom"
                            when: Config.options.material.bar.bottom
                            AnchorChanges {
                                target: rightPillCorner
                                anchors.top: undefined
                                anchors.bottom: barContent.bottom
                            }
                            PropertyChanges {
                                target: rightPillCorner
                                corner: RoundCorner.CornerEnum.BottomLeft
                            }
                        }
                        AnchorChanges {
                            target: rightPillCorner
                            anchors.top: barContent.top
                            anchors.bottom: undefined
                        }
                    }

                    // Round decorators
                    Loader {
                        id: roundDecorators
                        anchors {
                            left: parent.left
                            right: parent.right
                            top: barContent.bottom
                            bottom: undefined
                        }
                        height: Appearance.rounding.screenRounding
                        active: !barRoot.framed && showBarBackground && Config.options.material.bar.m3.cornerStyle === 0 && !barContent.centerOnly// Hug

                        states: State {
                            name: "bottom"
                            when: Config.options.material.bar.bottom
                            AnchorChanges {
                                target: roundDecorators
                                anchors {
                                    right: parent.right
                                    left: parent.left
                                    top: undefined
                                    bottom: barContent.top
                                }
                            }
                        }

                        sourceComponent: Item {
                            property alias leftPlate: leftCorner
                            property alias rightPlate: rightCorner
                            implicitHeight: Appearance.rounding.screenRounding
                            RoundCorner {
                                id: leftCorner
                                anchors {
                                    top: parent.top
                                    bottom: parent.bottom
                                    left: parent.left
                                }

                                implicitSize: Appearance.rounding.screenRounding
                                color: showBarBackground ? barContent.glassFill : "transparent"

                                corner: RoundCorner.CornerEnum.TopLeft
                                states: State {
                                    name: "bottom"
                                    when: Config.options.material.bar.bottom
                                    PropertyChanges {
                                        leftCorner.corner: RoundCorner.CornerEnum.BottomLeft
                                    }
                                }
                            }
                            RoundCorner {
                                id: rightCorner
                                anchors {
                                    right: parent.right
                                    top: !Config.options.material.bar.bottom ? parent.top : undefined
                                    bottom: Config.options.material.bar.bottom ? parent.bottom : undefined
                                }
                                implicitSize: Appearance.rounding.screenRounding
                                color: showBarBackground ? barContent.glassFill : "transparent"

                                corner: RoundCorner.CornerEnum.TopRight
                                states: State {
                                    name: "bottom"
                                    when: Config.options.material.bar.bottom
                                    PropertyChanges {
                                        rightCorner.corner: RoundCorner.CornerEnum.BottomRight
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
