pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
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

// On-demand Exclusive app drawer & prefix launcher (`;` clip, `:` emoji, `$` cmd, `?` web) for SiLKNiR.
// Accessible via IPC (`inir silknir toggle drawer` / `overview`) in interactive and ambient modes,
// suppressed on lockscreen, and releases WlrKeyboardFocus.Exclusive synchronously on close or Polkit.
Scope {
    id: root

    Component.onDestruction: {
        if (LauncherSearch.query.length > 0)
            LauncherSearch.query = ""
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
            readonly property bool open: SilkState.worn
                && SilkState.drawerOpen
                && !GlobalStates.screenLocked
                && screenScope.isTargetScreen
            readonly property bool canGrabFocus: screenScope.open
                && !PolkitService.active
                && !GlobalStates.settingsNativeDialogOpen

            LazyLoader {
                active: screenScope.isTargetScreen

                PanelWindow {
                    id: drawerWin
                    screen: screenScope.modelData
                    color: "transparent"

                    WlrLayershell.namespace: "quickshell:silknir-drawer"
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
                        windows: [drawerWin]
                        active: false
                        onCleared: {
                            if (!focusGrab.active && screenScope.open)
                                SilkState.close("drawer")
                        }
                    }

                    Item {
                        id: drawerRoot
                        anchors.fill: parent
                        visible: screenScope.open

                        SilkPanelMotion {
                            id: drawerMotion
                            open: screenScope.open
                            direction: "left"
                        }

                        property int selectedIdx: 0

                        SilkDrawerResults {
                            id: resultsEngine
                            rawText: searchInput.text
                        }

                        function resetAndFocus(): void {
                            drawerRoot.selectedIdx = 0
                            const initial = String(GlobalStates.overviewSearchPrefix ?? "")
                            if (initial.length > 0)
                                GlobalStates.overviewSearchPrefix = ""
                            searchInput.text = initial
                            LauncherSearch.query = resultsEngine.activeMode === "apps" ? initial : ""
                            resultsEngine.ensureModeLoaded(initial)
                            searchInput.forceActiveFocus()
                            searchInput.cursorPosition = searchInput.text.length
                            Qt.callLater(() => {
                                if (screenScope.open)
                                    searchInput.forceActiveFocus()
                            })
                        }

                        function clearSearch(): void {
                            drawerRoot.selectedIdx = 0
                            if (searchInput.text.length > 0)
                                searchInput.text = ""
                            if (LauncherSearch.query.length > 0)
                                LauncherSearch.query = ""
                        }

                        function selectModePrefix(prefix: string): void {
                            searchInput.text = resultsEngine.applyModePrefix(searchInput.text, prefix)
                            resultsEngine.ensureModeLoaded(searchInput.text)
                            searchInput.forceActiveFocus()
                            searchInput.cursorPosition = searchInput.text.length
                        }

                        function stepSelection(delta: int): void {
                            const count = resultsEngine.displayItems.length
                            if (count <= 0) return
                            drawerRoot.selectedIdx = ((drawerRoot.selectedIdx + delta) % count + count) % count
                        }

                        Connections {
                            target: resultsEngine
                            function onDisplayItemsChanged(): void {
                                if (drawerRoot.selectedIdx >= resultsEngine.displayItems.length)
                                    drawerRoot.selectedIdx = 0
                            }
                        }

                        Component.onCompleted: {
                            if (screenScope.open)
                                drawerRoot.resetAndFocus()
                        }

                        Connections {
                            target: screenScope
                            function onOpenChanged(): void {
                                if (screenScope.open)
                                    drawerRoot.resetAndFocus()
                                else
                                    drawerRoot.clearSearch()
                            }
                        }

                        Shortcut {
                            sequence: "Escape"
                            enabled: screenScope.open
                            onActivated: SilkState.close("drawer")
                        }

                        // Subtle modal scrim + click-outside dismiss
                        Rectangle {
                            anchors.fill: parent
                            opacity: drawerMotion.scrimOpacity
                            color: ColorUtils.applyAlpha(SilkStyle.colorVoid, 0.28)

                            MouseArea {
                                anchors.fill: parent
                                enabled: screenScope.open
                                acceptedButtons: Qt.AllButtons
                                onPressed: SilkState.close("drawer")
                            }
                        }

                        // Left-docked Silksong app drawer shell aligned cleanly inside SilkTab and SilkFrame
                        Item {
                            id: drawerShell
                            readonly property int leftOffset: (SilkConfig.frameMode === "interactive" && SilkConfig.tabEnabled)
                                ? SilkStyle.drawerMarginLeft
                                : SilkStyle.frameMarginHorizontal

                            anchors.left: parent.left
                            anchors.leftMargin: drawerShell.leftOffset
                            anchors.top: parent.top
                            anchors.topMargin: SilkStyle.overlayMarginVertical
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: SilkStyle.overlayMarginVertical
                            width: Math.min(
                                SilkStyle.drawerWidth,
                                Math.max(296, drawerRoot.width - drawerShell.leftOffset - SilkStyle.overlayMarginHorizontal)
                            )

                            opacity: drawerMotion.cardOpacity
                            transform: [
                                Translate { x: drawerMotion.offsetX; y: drawerMotion.offsetY },
                                Scale {
                                    origin.x: 0
                                    origin.y: drawerShell.height / 2
                                    xScale: drawerMotion.scaleX
                                    yScale: drawerMotion.scaleY
                                }
                            ]

                            // 2 px reactive silk halo outside clipped card (disabled in eco / lowPower)
                            Rectangle {
                                anchors.fill: drawerCard
                                anchors.margins: -2
                                visible: drawerCard.visible && SilkConfig.haloEffective
                                radius: drawerCard.radius + 2
                                color: "transparent"
                                border.width: 2
                                border.color: searchInput.activeFocus
                                    ? SilkStyle.colorHaloActive
                                    : SilkStyle.colorHaloIdle
                            }

                            // Clipped dark-glass side drawer card
                            Rectangle {
                                id: drawerCard
                                anchors.fill: parent
                                radius: SilkStyle.radiusPanel
                                clip: true
                                color: SilkStyle.surfaceCardFill(SilkConfig.panelAlpha)
                                border.width: 1
                                border.color: searchInput.activeFocus
                                    ? SilkStyle.colorAmber
                                    : SilkStyle.colorPanelBorder

                                SilkSurfaceEffect {
                                    targetRadius: drawerCard.radius
                                    alphaPercent: SilkConfig.panelAlpha
                                    accentActive: searchInput.activeFocus
                                }

                                // Absorb clicks inside the card so scrim dismiss does not fire
                                MouseArea {
                                    anchors.fill: parent
                                    acceptedButtons: Qt.AllButtons
                                    onPressed: mouse => { mouse.accepted = true }
                                }

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10

                                    SilkOrnamentBar {
                                        Layout.fillWidth: true
                                        variant: "top"
                                        strokeColor: SilkStyle.colorSilk
                                    }

                                    // Drawer header row
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Text {
                                            text: resultsEngine.modeIcon
                                            font.family: SilkStyle.fontIcon
                                            font.pixelSize: SilkStyle.typeTitle
                                            color: SilkStyle.colorAmber
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: resultsEngine.modeTitle
                                            font.family: SilkStyle.fontDisplay
                                            font.pixelSize: SilkStyle.typeLabel
                                            font.weight: Font.DemiBold
                                            color: SilkStyle.colorSilk
                                        }

                                        Text {
                                            text: String(resultsEngine.displayItems.length)
                                            font.family: SilkStyle.fontMono
                                            font.pixelSize: SilkStyle.typeFootnote
                                            color: SilkStyle.colorMute
                                        }
                                    }

                                    // Search input pill
                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: 36
                                        radius: 18
                                        color: SilkStyle.fillQuiet
                                        border.width: 1
                                        border.color: searchInput.activeFocus ? SilkStyle.colorAmber : SilkStyle.colorThread

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 12
                                            anchors.rightMargin: 8
                                            spacing: 8

                                            Text {
                                                text: "search"
                                                font.family: SilkStyle.fontIcon
                                                font.pixelSize: SilkStyle.typeLabel
                                                color: searchInput.activeFocus ? SilkStyle.colorAmber : SilkStyle.colorMute
                                            }

                                            Item {
                                                Layout.fillWidth: true
                                                Layout.fillHeight: true

                                                Text {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    anchors.left: parent.left
                                                    anchors.right: parent.right
                                                    visible: searchInput.text.length === 0
                                                    text: Translation.tr("Apps, ; clip, : emoji, $ cmd, ? web...")
                                                    elide: Text.ElideRight
                                                    font.family: SilkStyle.fontBody
                                                    font.pixelSize: SilkStyle.typeMeta
                                                    color: SilkStyle.colorMute
                                                }

                                                TextInput {
                                                    id: searchInput
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    anchors.left: parent.left
                                                    anchors.right: parent.right
                                                    color: SilkStyle.colorSilk
                                                    selectionColor: SilkStyle.fillActive
                                                    selectedTextColor: SilkStyle.colorSilk
                                                    font.family: SilkStyle.fontBody
                                                    font.pixelSize: SilkStyle.typeMeta
                                                    clip: true
                                                    selectByMouse: true

                                                    onTextChanged: {
                                                        drawerRoot.selectedIdx = 0
                                                        resultsEngine.ensureModeLoaded(searchInput.text)
                                                        LauncherSearch.query = resultsEngine.activeMode === "apps"
                                                            ? searchInput.text
                                                            : ""
                                                    }

                                                    Keys.onEscapePressed: event => { SilkState.close("drawer"); event.accepted = true }
                                                    Keys.onUpPressed: event => { drawerRoot.stepSelection(-1); event.accepted = true }
                                                    Keys.onDownPressed: event => { drawerRoot.stepSelection(1); event.accepted = true }
                                                    Keys.onTabPressed: event => { drawerRoot.stepSelection(1); event.accepted = true }
                                                    Keys.onBacktabPressed: event => { drawerRoot.stepSelection(-1); event.accepted = true }
                                                    Keys.onReturnPressed: event => { resultsEngine.activateSelected(drawerRoot.selectedIdx); event.accepted = true }
                                                    Keys.onEnterPressed: event => { resultsEngine.activateSelected(drawerRoot.selectedIdx); event.accepted = true }
                                                    Keys.onPressed: event => {
                                                        if (event.key === Qt.Key_PageUp) {
                                                            drawerRoot.stepSelection(-6)
                                                            event.accepted = true
                                                        } else if (event.key === Qt.Key_PageDown) {
                                                            drawerRoot.stepSelection(6)
                                                            event.accepted = true
                                                        }
                                                    }
                                                }
                                            }

                                            // Clear search button
                                            Rectangle {
                                                visible: searchInput.text.length > 0
                                                Layout.preferredWidth: 22
                                                Layout.preferredHeight: 22
                                                radius: 11
                                                color: clearMouse.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
                                                border.width: 1
                                                border.color: SilkStyle.colorThread

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "close"
                                                    font.family: SilkStyle.fontIcon
                                                    font.pixelSize: SilkStyle.typeFootnote
                                                    color: SilkStyle.colorBone
                                                }

                                                MouseArea {
                                                    id: clearMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        searchInput.text = ""
                                                        searchInput.forceActiveFocus()
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    // Mode prefix chips (; : $ ?)
                                    RowLayout {
                                        visible: SilkConfig.drawerShowModeChips
                                        Layout.fillWidth: true
                                        spacing: 4

                                        Repeater {
                                            model: [
                                                { mode: "apps", prefix: "", label: Translation.tr("Apps") },
                                                { mode: "clipboard", prefix: resultsEngine.clipPrefix, label: resultsEngine.clipPrefix + " " + Translation.tr("Clip") },
                                                { mode: "emoji", prefix: resultsEngine.emojiPrefix, label: resultsEngine.emojiPrefix + " " + Translation.tr("Emoji") },
                                                { mode: "command", prefix: resultsEngine.termPrefix, label: resultsEngine.termPrefix + " " + Translation.tr("Cmd") },
                                                { mode: "web", prefix: resultsEngine.webPrefix, label: resultsEngine.webPrefix + " " + Translation.tr("Web") }
                                            ]

                                            delegate: Rectangle {
                                                id: modeChip
                                                required property var modelData
                                                readonly property bool activeChip: resultsEngine.activeMode === modeChip.modelData.mode

                                                Layout.fillWidth: true
                                                implicitHeight: 22
                                                radius: SilkStyle.radiusChip
                                                color: modeChip.activeChip
                                                    ? SilkStyle.fillActive
                                                    : (chipMouse.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet)
                                                border.width: 1
                                                border.color: modeChip.activeChip ? SilkStyle.colorAmber : SilkStyle.colorThread

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: modeChip.modelData.label
                                                    font.family: SilkStyle.fontMono
                                                    font.pixelSize: SilkStyle.typeMicro
                                                    font.weight: modeChip.activeChip ? Font.DemiBold : Font.Normal
                                                    color: modeChip.activeChip ? SilkStyle.colorAmber : SilkStyle.colorBone
                                                }

                                                MouseArea {
                                                    id: chipMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: drawerRoot.selectModePrefix(modeChip.modelData.prefix)
                                                }
                                            }
                                        }
                                    }

                                    // Silk thread divider
                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 1
                                        color: SilkStyle.colorThread
                                    }

                                    // Virtualized results list with strict clip bounds
                                    SilkDrawerList {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        Layout.minimumHeight: 0
                                        items: resultsEngine.displayItems
                                        selectedIndex: drawerRoot.selectedIdx
                                        emptyMessage: resultsEngine.emptyMessage
                                        onItemHovered: idx => { drawerRoot.selectedIdx = idx }
                                        onItemActivated: item => resultsEngine.activateItem(item)
                                    }

                                    // Silksong bottom ornamental divider
                                    SilkOrnamentBar {
                                        visible: SilkConfig.drawerShowFooterHints
                                        Layout.fillWidth: true
                                        variant: "bottom"
                                        strokeColor: SilkStyle.colorSilk
                                    }

                                    // Compact keyboard hints footer
                                    RowLayout {
                                        visible: SilkConfig.drawerShowFooterHints
                                        Layout.fillWidth: true
                                        spacing: 12

                                        Text {
                                            text: "↑↓ " + Translation.tr("Navigate")
                                            font.family: SilkStyle.fontMono
                                            font.pixelSize: SilkStyle.typeMicro
                                            color: SilkStyle.colorMute
                                        }

                                        Text {
                                            text: "↵ " + Translation.tr("Open")
                                            font.family: SilkStyle.fontMono
                                            font.pixelSize: SilkStyle.typeMicro
                                            color: SilkStyle.colorMute
                                        }

                                        Item { Layout.fillWidth: true }

                                        Text {
                                            text: "Esc " + Translation.tr("Close")
                                            font.family: SilkStyle.fontMono
                                            font.pixelSize: SilkStyle.typeMicro
                                            color: SilkStyle.colorMute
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
