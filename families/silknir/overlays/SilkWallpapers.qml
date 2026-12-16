pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.silknir.core
import qs.modules.silknir.frame

// On-demand Exclusive Silksong wallpaper picker (iNiR 3.2.1 parity):
// Library / Favorites / Wallhaven / Live MP4, selectable view modes (Inclinado / Galería / Cuadrícula),
// text/path search (~/...), breadcrumbs, favorites star, explicit Desktop / Overview / Apply,
// and instant adaptive palette preview (zero MultiEffect/blur; animations paused when hidden).
Scope {
    id: root

    readonly property bool anyOpenFlag: SilkState.worn && !GlobalStates.screenLocked
        && (SilkState.wallpapersOpen
            || GlobalStates.wallpaperSelectorOpen
            || GlobalStates.coverflowSelectorOpen
            || GlobalStates.wallpaperLauncherOpen)

    readonly property string viewMode: SilkConfig.wallpaperViewMode

    function finishClose(): void {
        GlobalStates.wallpaperSelectorOpen = false
        GlobalStates.coverflowSelectorOpen = false
        GlobalStates.wallpaperLauncherOpen = false
        if (SilkState.wallpapersOpen)
            SilkState.close("wallpapers")
    }

    SilkWallpapersController {
        id: ctrl
        active: root.anyOpenFlag
        screen: SilkState.targetScreen
        onClosed: root.finishClose()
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
                const targetName = SilkState.targetScreen?.name ?? ""
                if (targetName.length > 0 && targetName === screenScope.screenName) return true
                const hasMatch = targetName.length > 0 && screens.some(s => (s?.name ?? "") === targetName)
                return !hasMatch && screens[0] === screenScope.modelData
            }
            readonly property bool open: root.anyOpenFlag && screenScope.isTargetScreen
            readonly property bool canGrabFocus: screenScope.open
                && !PolkitService.active
                && !GlobalStates.settingsNativeDialogOpen

            LazyLoader {
                active: screenScope.isTargetScreen

                PanelWindow {
                    id: wallWin
                    screen: screenScope.modelData
                    color: "transparent"

                    WlrLayershell.namespace: "quickshell:silknir-wallpapers"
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
                        onTriggered: { if (CompositorService.isHyprland && screenScope.canGrabFocus) focusGrab.active = true }
                    }

                    Component.onCompleted: { if (CompositorService.isHyprland && screenScope.canGrabFocus) delayedGrabTimer.restart() }

                    Connections {
                        target: screenScope
                        function onCanGrabFocusChanged(): void {
                            if (!screenScope.canGrabFocus) { delayedGrabTimer.stop(); focusGrab.active = false }
                            else if (CompositorService.isHyprland) delayedGrabTimer.restart()
                        }
                    }

                    CompositorFocusGrab {
                        id: focusGrab
                        windows: [wallWin]
                        active: false
                        onCleared: { if (!focusGrab.active && screenScope.open) ctrl.close() }
                    }

                    Item {
                        id: wallRoot
                        anchors.fill: parent
                        focus: screenScope.open
                        visible: screenScope.open

                        SilkPanelMotion {
                            id: wallMotion
                            open: screenScope.open
                            direction: "center"
                        }

                        function grabNavigationFocus(): void {
                            wallRoot.forceActiveFocus()
                            Qt.callLater(() => {
                                if (screenScope.open && !wallFooter.searchFocused)
                                    wallRoot.forceActiveFocus()
                            })
                        }

                        function activeViewItem(): var {
                            return root.viewMode === "skewed"
                                ? reelLoader.item
                                : (root.viewMode === "gallery" ? galleryLoader.item : gridLoader.item)
                        }

                        function ensureSelectedVisible(): void {
                            const activeView = wallRoot.activeViewItem()
                            if (activeView && typeof activeView.ensureVisible === "function")
                                activeView.ensureVisible(ctrl.selectedIndex)
                        }

                        function step(delta: int): void {
                            ctrl.move(delta)
                            wallRoot.ensureSelectedVisible()
                        }

                        function verticalStep(dir: int): void {
                            if (root.viewMode === "grid") {
                                const cols = gridLoader.item ? Number(gridLoader.item.columns ?? 3) : 3
                                wallRoot.step(dir * Math.max(1, cols))
                            } else {
                                wallRoot.step(dir)
                            }
                        }

                        function applySelected(shiftHeld: bool): void {
                            const target = shiftHeld ? "backdrop" : ctrl.applyTarget
                            ctrl.applyEntry(ctrl.selected, target)
                        }

                        function setViewMode(mode: string): void {
                            SilkConfig.setValue("wallpaperViewMode", mode)
                            Qt.callLater(() => wallRoot.ensureSelectedVisible())
                            if (!wallFooter.searchFocused)
                                wallRoot.grabNavigationFocus()
                        }

                        function handleEscape(): void {
                            if (wallFooter.searchFocused) {
                                wallFooter.clearSearch()
                                wallRoot.grabNavigationFocus()
                                return
                            }
                            ctrl.close()
                        }

                        Component.onCompleted: {
                            if (screenScope.open)
                                wallRoot.grabNavigationFocus()
                        }

                        Connections {
                            target: screenScope
                            function onOpenChanged(): void {
                                if (screenScope.open) {
                                    wallFooter.clearSearch()
                                    wallRoot.grabNavigationFocus()
                                }
                            }
                        }

                        Shortcut {
                            sequence: "Escape"
                            enabled: screenScope.open
                            onActivated: wallRoot.handleEscape()
                        }

                        Keys.onPressed: event => {
                            if (!screenScope.open) return
                            const ctrlHeld = Boolean(event.modifiers & Qt.ControlModifier)
                            const shiftHeld = Boolean(event.modifiers & Qt.ShiftModifier)

                            if (ctrlHeld && event.key === Qt.Key_F) {
                                wallFooter.focusSearch()
                                event.accepted = true
                                return
                            }
                            if (event.key === Qt.Key_Escape) {
                                wallRoot.handleEscape()
                                event.accepted = true
                                return
                            }
                            if (event.key === Qt.Key_Tab) {
                                ctrl.cycleSource(1)
                                event.accepted = true
                                return
                            }
                            if (event.key === Qt.Key_Backtab) {
                                ctrl.cycleSource(-1)
                                event.accepted = true
                                return
                            }

                            // Navigation & single-key shortcuts only when search input does not hold focus
                            if (wallFooter.searchFocused) return

                            if (event.key === Qt.Key_Slash) {
                                wallFooter.focusSearch()
                                event.accepted = true
                            } else if (event.key === Qt.Key_Left) {
                                wallRoot.step(-1)
                                event.accepted = true
                            } else if (event.key === Qt.Key_Right) {
                                wallRoot.step(1)
                                event.accepted = true
                            } else if (event.key === Qt.Key_Up) {
                                wallRoot.verticalStep(-1)
                                event.accepted = true
                            } else if (event.key === Qt.Key_Down) {
                                wallRoot.verticalStep(1)
                                event.accepted = true
                            } else if (event.key === Qt.Key_Home) {
                                ctrl.select(0)
                                wallRoot.ensureSelectedVisible()
                                event.accepted = true
                            } else if (event.key === Qt.Key_End) {
                                ctrl.select(Math.max(0, ctrl.count - 1))
                                wallRoot.ensureSelectedVisible()
                                event.accepted = true
                            } else if (event.key === Qt.Key_PageUp) {
                                wallRoot.step(-6)
                                event.accepted = true
                            } else if (event.key === Qt.Key_PageDown) {
                                wallRoot.step(6)
                                event.accepted = true
                            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                wallRoot.applySelected(shiftHeld)
                                event.accepted = true
                            } else if (event.key === Qt.Key_1) {
                                wallRoot.setViewMode("skewed")
                                event.accepted = true
                            } else if (event.key === Qt.Key_2) {
                                wallRoot.setViewMode("gallery")
                                event.accepted = true
                            } else if (event.key === Qt.Key_3) {
                                wallRoot.setViewMode("grid")
                                event.accepted = true
                            } else if (event.key === Qt.Key_F && !ctrlHeld) {
                                ctrl.toggleFavorite(ctrl.selected)
                                event.accepted = true
                            }
                        }

                        // Subtle modal scrim (keeps live wallpaper preview clearly visible)
                        Rectangle {
                            anchors.fill: parent
                            opacity: wallMotion.scrimOpacity
                            color: ColorUtils.applyAlpha(SilkStyle.colorVoid, 0.22)
                            MouseArea {
                                anchors.fill: parent
                                enabled: screenScope.open
                                acceptedButtons: Qt.AllButtons
                                onPressed: ctrl.close()
                            }
                        }

                        // Silksong dark-glass wallpaper picker card
                        Item {
                            id: pickerShell
                            anchors.centerIn: parent
                            width: Math.min(920, Math.max(500, wallRoot.width - SilkStyle.overlayMarginHorizontal * 2))
                            height: Math.min(540, Math.max(360, wallRoot.height - SilkStyle.overlayMarginVertical * 2))
                            opacity: wallMotion.cardOpacity
                            transform: [
                                Translate { x: wallMotion.offsetX; y: wallMotion.offsetY },
                                Scale {
                                    origin.x: pickerShell.width / 2
                                    origin.y: pickerShell.height / 2
                                    xScale: wallMotion.scaleX
                                    yScale: wallMotion.scaleY
                                }
                            ]

                            Loader {
                                active: pickerShell.visible
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: pickerCard.top
                                anchors.bottomMargin: -2
                                z: 5
                                sourceComponent: SilkCrest { strokeColor: SilkStyle.colorAmber }
                            }

                            Rectangle {
                                anchors.fill: pickerCard
                                anchors.margins: -2
                                visible: pickerCard.visible && SilkConfig.haloEffective
                                radius: pickerCard.radius + 2
                                color: "transparent"
                                border.width: 2
                                border.color: screenScope.open ? SilkStyle.colorHaloActive : SilkStyle.colorHaloIdle
                            }

                            Rectangle {
                                id: pickerCard
                                anchors.fill: parent
                                radius: SilkStyle.radiusPanel
                                clip: true
                                color: SilkStyle.surfaceCardFill(SilkConfig.panelAlpha)
                                border.width: 1
                                border.color: ColorUtils.applyAlpha(SilkStyle.colorSilk, 0.28)

                                SilkSurfaceEffect {
                                    targetRadius: pickerCard.radius
                                    alphaPercent: SilkConfig.panelAlpha
                                    accentActive: true
                                }

                                // Subtle inner white-silk hairline + needle diamond corners
                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 4
                                    radius: Math.max(4, pickerCard.radius - 4)
                                    color: "transparent"
                                    border.width: 1
                                    border.color: ColorUtils.applyAlpha(SilkStyle.colorSilk, 0.14)
                                }
                                Rectangle { anchors.top: parent.top; anchors.left: parent.left; anchors.margins: 7; width: 5; height: 5; rotation: 45; color: SilkStyle.colorAmber; opacity: 0.72 }
                                Rectangle { anchors.top: parent.top; anchors.right: parent.right; anchors.margins: 7; width: 5; height: 5; rotation: 45; color: SilkStyle.colorAmber; opacity: 0.72 }
                                Rectangle { anchors.bottom: parent.bottom; anchors.left: parent.left; anchors.margins: 7; width: 5; height: 5; rotation: 45; color: SilkStyle.colorAmber; opacity: 0.72 }
                                Rectangle { anchors.bottom: parent.bottom; anchors.right: parent.right; anchors.margins: 7; width: 5; height: 5; rotation: 45; color: SilkStyle.colorAmber; opacity: 0.72 }

                                MouseArea {
                                    anchors.fill: parent
                                    acceptedButtons: Qt.AllButtons
                                    onPressed: mouse => { mouse.accepted = true }
                                }

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 8

                                    SilkWallpapersHeader {
                                        Layout.fillWidth: true
                                        sourceTab: ctrl.sourceTab
                                        onlineEnabled: ctrl.onlineEnabled
                                        applyTarget: ctrl.applyTarget
                                        hasSelection: ctrl.selected !== null
                                        isFavorite: ctrl.isFavorite(ctrl.selected)
                                        downloadingKey: ctrl.downloadingKey
                                        downloadProgress: ctrl.downloadProgress
                                        onTabSelected: tabId => { ctrl.setSource(tabId); wallRoot.grabNavigationFocus() }
                                        onFavoriteToggled: { ctrl.toggleFavorite(ctrl.selected); wallRoot.grabNavigationFocus() }
                                        onApplyRequested: target => {
                                            if (target.length > 0) ctrl.setApplyTarget(target)
                                            ctrl.applyEntry(ctrl.selected, target || ctrl.applyTarget)
                                        }
                                        onCloseRequested: ctrl.close()
                                    }

                                    // Breadcrumbs + selected status + quick places
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 5

                                        Row {
                                            visible: ctrl.sourceTab === "library"
                                            spacing: 4

                                            Rectangle {
                                                implicitWidth: 24
                                                implicitHeight: 22
                                                radius: 11
                                                color: upMa.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
                                                border.width: 1
                                                border.color: SilkStyle.colorThread
                                                Text { anchors.centerIn: parent; text: "arrow_upward"; font.family: SilkStyle.fontIcon; font.pixelSize: SilkStyle.typeMicro; color: SilkStyle.colorBone }
                                                MouseArea { id: upMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Wallpapers.navigateUp() }
                                            }

                                            Repeater {
                                                model: ctrl.crumbs
                                                delegate: Rectangle {
                                                    id: crChip
                                                    required property var modelData
                                                    required property int index
                                                    readonly property bool last: crChip.index === ctrl.crumbs.length - 1
                                                    implicitWidth: crTxt.implicitWidth + 10
                                                    implicitHeight: 22
                                                    radius: 11
                                                    color: crChip.last ? SilkStyle.fillActive : SilkStyle.fillQuiet
                                                    border.width: 1
                                                    border.color: crChip.last ? SilkStyle.colorAmber : SilkStyle.colorThread
                                                    Text {
                                                        id: crTxt
                                                        anchors.centerIn: parent
                                                        text: (crChip.index > 0 ? "/ " : "") + String(crChip.modelData.label)
                                                        font.family: SilkStyle.fontMono
                                                        font.pixelSize: SilkStyle.typeMicro
                                                        color: crChip.last ? SilkStyle.colorSilk : SilkStyle.colorBone
                                                    }
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ctrl.openFolder(String(crChip.modelData.path)) }
                                                }
                                            }
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            text: {
                                                if (ctrl.searching) return Translation.tr("Searching...")
                                                if (ctrl.pathMode) return Translation.tr("Press Enter to open path")
                                                if (ctrl.selected)
                                                    return "[" + (ctrl.selectedIndex + 1) + "/" + ctrl.count + "] " + ctrl.selected.title
                                                        + (ctrl.selected.video ? " · MP4" : (ctrl.selected.gif ? " · GIF" : ""))
                                                return Translation.tr("Select a wallpaper")
                                            }
                                            font.family: SilkStyle.fontMono
                                            font.pixelSize: SilkStyle.typeMicro
                                            color: SilkStyle.colorBone
                                        }

                                        Repeater {
                                            model: ctrl.sourceTab === "library"
                                                ? [
                                                    { label: Translation.tr("Wallpapers"), path: Wallpapers.wallpapersHome },
                                                    { label: Translation.tr("Pictures"), path: ctrl.homePath + "/Pictures" }
                                                ]
                                                : []
                                            delegate: Rectangle {
                                                id: plChip
                                                required property var modelData
                                                readonly property bool cur: ctrl.folderPath === String(plChip.modelData.path)
                                                implicitWidth: plTxt.implicitWidth + 10
                                                implicitHeight: 22
                                                radius: 11
                                                color: plChip.cur ? SilkStyle.fillActive : SilkStyle.fillQuiet
                                                border.width: 1
                                                border.color: plChip.cur ? SilkStyle.colorAmber : SilkStyle.colorThread
                                                Text { id: plTxt; anchors.centerIn: parent; text: String(plChip.modelData.label); font.family: SilkStyle.fontMono; font.pixelSize: SilkStyle.typeMicro; color: plChip.cur ? SilkStyle.colorSilk : SilkStyle.colorMute }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ctrl.openFolder(String(plChip.modelData.path)) }
                                            }
                                        }
                                    }

                                    // Compact subfolder strip
                                    ListView {
                                        visible: ctrl.sourceTab === "library" && ctrl.libraryFolders.length > 0
                                        Layout.fillWidth: true
                                        implicitHeight: visible ? 22 : 0
                                        orientation: ListView.Horizontal
                                        spacing: 5
                                        clip: true
                                        model: ctrl.libraryFolders
                                        delegate: Rectangle {
                                            id: subChip
                                            required property var modelData
                                            implicitWidth: subRow.implicitWidth + 12
                                            height: 22
                                            radius: 11
                                            color: subMa.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
                                            border.width: 1
                                            border.color: SilkStyle.colorThread
                                            Row {
                                                id: subRow
                                                anchors.centerIn: parent
                                                spacing: 4
                                                Text { text: "folder"; font.family: SilkStyle.fontIcon; font.pixelSize: SilkStyle.typeMicro; color: SilkStyle.colorAmber; anchors.verticalCenter: parent.verticalCenter }
                                                Text { text: String(subChip.modelData.name); font.family: SilkStyle.fontMono; font.pixelSize: SilkStyle.typeMicro; color: SilkStyle.colorBone; anchors.verticalCenter: parent.verticalCenter }
                                            }
                                            MouseArea { id: subMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ctrl.openFolder(String(subChip.modelData.path)) }
                                        }
                                    }

                                    // Main view area: Inclinado (skewed) | Galería (gallery) | Cuadrícula (grid)
                                    Item {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        Layout.minimumHeight: 0

                                        Loader {
                                            id: reelLoader
                                            anchors.fill: parent
                                            active: screenScope.open && root.viewMode === "skewed"
                                            sourceComponent: SilkWallpapersReel {
                                                entries: ctrl.entries
                                                selectedIndex: ctrl.selectedIndex
                                                applyTarget: ctrl.applyTarget
                                                monitorName: ctrl.monitorName
                                                searching: ctrl.searching
                                                onItemSelected: idx => { ctrl.select(idx); wallRoot.grabNavigationFocus() }
                                                onItemApplied: idx => { ctrl.select(idx); ctrl.applyEntry(ctrl.selected, ctrl.applyTarget) }
                                                onFavoriteToggled: entry => ctrl.toggleFavorite(entry)
                                            }
                                        }

                                        Loader {
                                            id: galleryLoader
                                            anchors.fill: parent
                                            active: screenScope.open && root.viewMode === "gallery"
                                            sourceComponent: SilkWallpapersGallery {
                                                entries: ctrl.entries
                                                selected: ctrl.selected
                                                selectedIndex: ctrl.selectedIndex
                                                searching: ctrl.searching
                                                onItemSelected: idx => { ctrl.select(idx); wallRoot.grabNavigationFocus() }
                                                onItemApplied: idx => { ctrl.select(idx); ctrl.applyEntry(ctrl.selected, ctrl.applyTarget) }
                                                onFavoriteToggled: entry => ctrl.toggleFavorite(entry)
                                            }
                                        }

                                        Loader {
                                            id: gridLoader
                                            anchors.fill: parent
                                            active: screenScope.open && root.viewMode === "grid"
                                            sourceComponent: SilkWallpapersGrid {
                                                entries: ctrl.entries
                                                selectedIndex: ctrl.selectedIndex
                                                searching: ctrl.searching
                                                onItemSelected: idx => { ctrl.select(idx); wallRoot.grabNavigationFocus() }
                                                onItemApplied: idx => { ctrl.select(idx); ctrl.applyEntry(ctrl.selected, ctrl.applyTarget) }
                                                onFavoriteToggled: entry => ctrl.toggleFavorite(entry)
                                            }
                                        }
                                    }

                                    // Compact bottom bar extracted to SilkWallpapersFooter
                                    SilkWallpapersFooter {
                                        id: wallFooter
                                        Layout.fillWidth: true
                                        viewMode: root.viewMode
                                        pathMode: ctrl.pathMode
                                        isOnline: ctrl.isOnline
                                        provider: ctrl.provider
                                        livePreview: ctrl.livePreview
                                        syncAdaptive: ctrl.syncAdaptive
                                        onQueryEdited: text => ctrl.setQueryText(text)
                                        onSearchSubmitted: shiftHeld => {
                                            if (shiftHeld && !ctrl.pathMode) {
                                                wallRoot.applySelected(true)
                                            } else {
                                                ctrl.submitSearch()
                                                if (ctrl.query.length === 0) wallFooter.clearSearch()
                                            }
                                            wallRoot.grabNavigationFocus()
                                        }
                                        onSearchEscaped: wallRoot.grabNavigationFocus()
                                        onNavigateHorizontal: delta => wallRoot.step(delta)
                                        onNavigateVertical: dir => wallRoot.verticalStep(dir)
                                        onTabCycleRequested: delta => ctrl.cycleSource(delta)
                                        onViewModeSelected: mode => wallRoot.setViewMode(mode)
                                        onLivePreviewToggled: {
                                            SilkConfig.setValue("wallpaperLivePreview", !SilkConfig.wallpaperLivePreview)
                                            if (SilkConfig.wallpaperLivePreview) ctrl.schedulePreview()
                                            else { Wallpapers.cancelWallpaperPreview(); SilkStyle.previewAdaptiveOverride = false }
                                            wallRoot.grabNavigationFocus()
                                        }
                                        onSyncAdaptiveToggled: {
                                            SilkConfig.setValue("syncAdaptiveOnWallpaper", !SilkConfig.syncAdaptiveOnWallpaper)
                                            if (SilkConfig.syncAdaptiveOnWallpaper) ctrl.schedulePreview()
                                            else SilkStyle.previewAdaptiveOverride = false
                                            wallRoot.grabNavigationFocus()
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
