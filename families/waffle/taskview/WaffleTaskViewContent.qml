pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.waffle.looks
import qs.modules.waffle.state

Item {
    id: root
    signal closed

    required property var outputScreen
    readonly property string outputName: outputScreen?.name ?? ""
    readonly property bool isJay: CompositorService.isJay
    readonly property var workspaces: isJay
        ? CompositorService.jayWorkspacesOnOutput(outputName)
        : NiriService.allWorkspaces.filter(w => w.output === outputName)
    onWorkspacesChanged: refreshTimer.restart()
    readonly property int currentWorkspaceIdx: {
        const ws = workspaces.find(w => w.is_active || w.is_focused)
        return ws ? ws.idx : 1
    }

    readonly property real screenWidth: outputScreen?.width ?? 1920
    readonly property real screenHeight: outputScreen?.height ?? 1080

    // Thumbnail sizing
    readonly property real workspaceSpacing: Lattice.space9
    readonly property real thumbnailWidth: Math.round(Math.min(screenWidth * 0.38, 600))
    readonly property real thumbnailHeight: Math.round(thumbnailWidth * (screenHeight / screenWidth))
    readonly property real labelHeight: Lattice.controlHeight
    readonly property real labelSpacing: Lattice.space4
    readonly property real hintsSpacing: Lattice.space9
    readonly property real dotsHeight: Lattice.space5
    readonly property real hintsHeight: Lattice.rowHeight
    readonly property real totalHeight: thumbnailHeight + labelHeight + labelSpacing + hintsSpacing + hintsHeight + dotsHeight
    
    // View mode: "carousel" or "centered"
    readonly property string viewMode: Config.options?.waffles?.taskView?.mode ?? "centered"
    readonly property bool isCenteredMode: viewMode === "centered"
    
    // Search filter
    property string searchQuery: ""
    readonly property var filteredWindowItems: {
        if (searchQuery.length === 0) return cachedWindowItems
        const query = searchQuery.toLowerCase()
        return cachedWindowItems.filter(w => {
            const title = (w.window.title ?? "").toLowerCase()
            const appId = AppSearch.resolveWindowIdentity(w.window).toLowerCase()
            return title.includes(query) || appId.includes(query)
        })
    }
    
    // Auto-scroll to first result when searching
    onFilteredWindowItemsChanged: {
        if (searchQuery.length > 0 && filteredWindowItems.length > 0) {
            const firstResult = filteredWindowItems[0]
            if (firstResult && firstResult.workspaceSlot !== selectedSlot) {
                selectedSlot = firstResult.workspaceSlot
            }
            focusedWindowIndex = 0
        }
    }
    
    // Carousel state
    property int selectedSlot: {
        const idx = cachedWorkspaces.findIndex(ws => ws.is_active || ws.is_focused)
        return idx >= 0 ? idx : 0
    }
    readonly property int wsCount: Math.max(1, cachedWorkspaces.length)

    property int draggingFromWorkspace: -1
    property int dragTargetWorkspace: -1
    property bool isDragging: false
    property int draggingWindowId: -1
    
    // Keyboard navigation for windows
    property int focusedWindowIndex: -1
    
    // Cached data
    property var cachedWorkspaces: []
    property var cachedWindowItems: []
    
    // Preview counts for drag preview
    readonly property var previewCounts: {
        const _isDragging = isDragging
        const _targetWs = dragTargetWorkspace
        const _fromWs = draggingFromWorkspace
        const _draggedId = draggingWindowId
        const _items = cachedWindowItems
        const _workspaces = cachedWorkspaces
        
        const counts = {}
        for (let slot = 0; slot < _workspaces.length; slot++) {
            const ws = _workspaces[slot]
            if (!ws) continue
            
            let count = _items.filter(w => 
                w.workspaceSlot === slot && w.window.id !== _draggedId
            ).length
            
            if (_isDragging && _targetWs !== -1 && ws.idx === _targetWs) {
                count += 1
            }
            counts[slot] = count
        }
        return counts
    }

    width: screenWidth
    height: totalHeight

    function switchToWorkspace(idx: int): void {
        const selected = cachedWorkspaces.find(w => w.idx === idx)
        const ws = workspaces.find(w => w.id === selected?.id)
        if (!ws) return
        if (isJay) {
            if (!CompositorService.activateJayWorkspaceOnOutput(outputName, ws.id)) return
        } else if (!NiriService.switchToWorkspaceById(ws.id)) return
        WaffleState.taskViewOpen = false
    }

    function moveWindowToWorkspace(windowId: int, targetIdx: int): void {
        if (isJay) return
        const selected = cachedWorkspaces.find(w => w.idx === targetIdx)
        const ws = workspaces.find(w => w.id === selected?.id)
        if (ws) NiriService.moveWindowToWorkspaceById(windowId, ws.id, false)
    }

    function moveWindowToNewWorkspace(windowId: int): void {
        if (isJay) return
        const lastWs = workspaces[workspaces.length - 1]
        if (lastWs && !NiriService.windows.some(w => w.workspace_id === lastWs.id))
            NiriService.moveWindowToWorkspaceById(windowId, lastWs.id, false)
    }

    function renameWorkspace(wsIdx: int, newName: string): void {
        const names = Array.from(Config.options?.waffles?.taskView?.names ?? []).filter(entry => entry?.workspace !== wsIdx)
        names.push({ workspace: wsIdx, name: newName })
        Config.setNestedValue("waffles.taskView.names", names)
        refreshCache()
    }
    
    function closeEmptyWorkspace(wsIdx: int): void {
        // Focus another workspace first, then the empty one will be removed automatically by Niri
        const currentWs = cachedWorkspaces.find(ws => ws.idx === wsIdx)
        if (!currentWs) return
        
        // Find next non-empty workspace to switch to
        const otherWs = cachedWorkspaces.find(ws => 
            ws.idx !== wsIdx && cachedWindowItems.some(w => w.workspaceIdx === ws.idx)
        ) ?? cachedWorkspaces.find(ws => ws.idx !== wsIdx)
        
        if (otherWs) {
            NiriService.switchToWorkspaceById(otherWs.id)
            refreshTimer.interval = 300
            refreshTimer.start()
        }
    }
    
    function refreshCache(): void {
        if (isDragging) return
        const previous = cachedWorkspaces[selectedSlot]?.id
        const nextWorkspaces = workspaces.map(ws => ({
            id: ws.id,
            idx: ws.idx,
            name: ws.name,
            is_active: ws.is_active,
            is_focused: ws.is_focused,
            output: ws.output
        }))
        
        if (JSON.stringify(nextWorkspaces) !== JSON.stringify(cachedWorkspaces)) {
            cachedWorkspaces = nextWorkspaces
            const slot = cachedWorkspaces.findIndex(w => w.id === previous)
            selectedSlot = slot >= 0 ? slot : Math.max(0, cachedWorkspaces.findIndex(w => w.is_active || w.is_focused))
        }
        const wsList = cachedWorkspaces
        const result = []
        
        for (let wsIdx = 0; wsIdx < wsList.length; wsIdx++) {
            const ws = wsList[wsIdx]
            let wins = isJay
                ? (CompositorService.jayWorkspaceWindows(outputName, ws.id) ?? []).map(w => ({
                    id: w.id, app_id: w.app_id, title: w.title, workspace_id: ws.id,
                    is_focused: CompositorService.jayActiveWindow?.id === w.id,
                    layout: { pos_in_scrolling_layout: [w.x], tile_size: [Math.max(1, w.width), Math.max(1, w.height)] }
                }))
                : (NiriService.windows ?? []).filter(w => w.workspace_id === ws.id)
            
            // Sort windows by their X position in scrolling layout (column order)
            wins = wins.sort((a, b) => {
                const posA = a.layout?.pos_in_scrolling_layout?.[0] ?? 0
                const posB = b.layout?.pos_in_scrolling_layout?.[0] ?? 0
                return posA - posB
            })
            
            // Calculate total width of all windows in this workspace
            let totalWidth = 0
            for (const win of wins) {
                totalWidth += win.layout?.tile_size?.[0] ?? screenWidth
            }
            
            // Calculate cumulative X offset for each window
            let cumulativeX = 0
            
            for (let i = 0; i < wins.length; i++) {
                const win = wins[i]
                const tileWidth = win.layout?.tile_size?.[0] ?? screenWidth
                const tileHeight = win.layout?.tile_size?.[1] ?? screenHeight
                
                // Proportion is the ratio of this window's width to total workspace width
                const proportion = totalWidth > 0 ? tileWidth / totalWidth : 1
                // Offset is where this window starts (as proportion of total)
                const proportionOffset = totalWidth > 0 ? cumulativeX / totalWidth : 0
                
                result.push({
                    id: win.id,
                    window: {
                        id: win.id,
                        app_id: isJay ? win.app_id : AppSearch.resolveWindowIdentity(win),
                        title: win.title,
                        workspace_id: win.workspace_id,
                        is_focused: win.is_focused
                    },
                    tileWidth: tileWidth,
                    tileHeight: tileHeight,
                    totalTileWidth: totalWidth,
                    proportion: proportion,
                    proportionOffset: proportionOffset,
                    workspaceSlot: wsIdx,
                    workspaceIdx: ws.idx,
                    indexInWorkspace: i,
                    totalInWorkspace: wins.length
                })
                
                cumulativeX += tileWidth
            }
        }
        if (JSON.stringify(result) !== JSON.stringify(cachedWindowItems)) {
            cachedWindowItems = result
            if (!isJay) Qt.callLater(() => WindowPreviewService.captureForTaskView())
        }
    }
    
    Connections {
        target: WaffleState
        function onTaskViewOpenChanged(): void {
            if (WaffleState.taskViewOpen) {
                root.refreshCache()
            }
        }
    }
    
    Connections {
        target: NiriService
        enabled: !root.isJay
        function onWindowsChanged(): void { refreshTimer.restart() }
    }
    Connections {
        target: CompositorService
        enabled: root.isJay
        function onJayWindowsChanged(): void { refreshTimer.restart() }
        function onJayTreeReadyChanged(): void { refreshTimer.restart() }
        function onJayActiveWindowChanged(): void { refreshTimer.restart() }
    }

    Component.onCompleted: {
        if (isJay) CompositorService.setJayGeometryConsumer("waffle-taskview", true)
        refreshCache()
    }
    Component.onDestruction: {
        if (isJay) CompositorService.setJayGeometryConsumer("waffle-taskview", false)
    }

    Timer {
        id: refreshTimer
        interval: 150
        onTriggered: root.refreshCache()
    }

    function selectNext(): void {
        if (selectedSlot < wsCount - 1) {
            selectedSlot++
            focusedWindowIndex = -1
        }
    }
    function selectPrev(): void {
        if (selectedSlot > 0) {
            selectedSlot--
            focusedWindowIndex = -1
        }
    }
    
    // Get windows in current workspace slot
    function getWindowsInSlot(slot: int): var {
        return cachedWindowItems.filter(w => w.workspaceSlot === slot)
    }
    
    // Navigate between windows with Tab
    function focusNextWindow(): void {
        const windows = getWindowsInSlot(selectedSlot)
        if (windows.length === 0) return
        focusedWindowIndex = (focusedWindowIndex + 1) % windows.length
    }
    
    function focusPrevWindow(): void {
        const windows = getWindowsInSlot(selectedSlot)
        if (windows.length === 0) return
        focusedWindowIndex = focusedWindowIndex <= 0 ? windows.length - 1 : focusedWindowIndex - 1
    }
    
    // Get currently focused window data
    function getFocusedWindow(): var {
        const windows = getWindowsInSlot(selectedSlot)
        if (windows.length === 0) return null
        if (focusedWindowIndex < 0 || focusedWindowIndex >= windows.length) {
            return windows.find(w => w.window.is_focused) ?? windows[0]
        }
        return windows[focusedWindowIndex]
    }

    opacity: WaffleState.taskViewOpen ? 1 : 0
    scale: WaffleState.taskViewOpen ? 1 : 0.96
    
    Behavior on opacity { 
        NumberAnimation { 
            duration: Lattice.calm
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Lattice.decelerate
        } 
    }
    Behavior on scale { 
        NumberAnimation { 
            duration: Lattice.slow
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Lattice.decelerate
        } 
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: function(event) {
            const delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x
            if (delta > 0) root.selectPrev()
            else if (delta < 0) root.selectNext()
        }
    }
    
    Keys.onLeftPressed: selectPrev()
    Keys.onRightPressed: selectNext()
    Keys.onTabPressed: event => {
        if (event.modifiers & Qt.ShiftModifier) focusPrevInSearch()
        else focusNextInSearch()
        event.accepted = true
    }
    Keys.onBacktabPressed: { focusPrevInSearch() }
    
    // Navigate in search results or current workspace
    function focusNextInSearch(): void {
        if (searchQuery.length > 0 && filteredWindowItems.length > 0) {
            focusedWindowIndex = (focusedWindowIndex + 1) % filteredWindowItems.length
        } else {
            focusNextWindow()
        }
    }
    
    function focusPrevInSearch(): void {
        if (searchQuery.length > 0 && filteredWindowItems.length > 0) {
            focusedWindowIndex = focusedWindowIndex <= 0 ? filteredWindowItems.length - 1 : focusedWindowIndex - 1
        } else {
            focusPrevWindow()
        }
    }
    Keys.onReturnPressed: selectFocusedOrWorkspace()
    Keys.onEnterPressed: selectFocusedOrWorkspace()
    
    function selectFocusedOrWorkspace(): void {
        // If searching, select from filtered results
        if (searchQuery.length > 0 && filteredWindowItems.length > 0) {
            const idx = Math.max(0, Math.min(focusedWindowIndex, filteredWindowItems.length - 1))
            const win = filteredWindowItems[idx]
            if (win) {
                if (CompositorService.taskViewWindowAction(win.window.id, false))
                    WaffleState.taskViewOpen = false
                else switchToWorkspace(win.workspaceIdx)
                return
            }
        }
        
        // Normal mode - focus window or switch workspace
        const focusedWin = getFocusedWindow()
        if (focusedWin && CompositorService.taskViewWindowAction(focusedWin.window.id, false)) {
            WaffleState.taskViewOpen = false
        } else {
            const ws = cachedWorkspaces[selectedSlot]
            if (ws) switchToWorkspace(ws.idx)
        }
    }
    Keys.onEscapePressed: {
        if (searchQuery.length > 0) {
            searchQuery = ""
        } else {
            WaffleState.taskViewOpen = false
        }
    }
    
    // Type to search and keyboard shortcuts
    Keys.onPressed: (event) => {
        // Backspace to delete search
        if (event.key === Qt.Key_Backspace && searchQuery.length > 0) {
            searchQuery = searchQuery.slice(0, -1)
            event.accepted = true
            return
        }
        
        if (event.key === Qt.Key_F2) {
            desks.itemAt(selectedSlot)?.rename()
            event.accepted = true
            return
        }

        // Delete to close focused window
        if (event.key === Qt.Key_Delete && !event.modifiers) {
            const focusedWin = getFocusedWindow()
            if (focusedWin) {
                if (!CompositorService.taskViewWindowAction(focusedWin.window.id, true)) return
                refreshTimer.start()
                event.accepted = true
                return
            }
        }
        
        // Handle printable characters for search (charCode >= 32 filters control chars)
        if (event.text && event.text.length === 1 && !event.modifiers && event.text.charCodeAt(0) >= 32) {
            searchQuery += event.text
            event.accepted = true
        }
    }

    Item {
        id: carouselContainer
        anchors.fill: parent
        clip: false

        Item {
            id: contentContainer
            width: workspaceRow.width
            height: workspaceRow.height
            y: 0
            x: Math.round((root.screenWidth / 2) - (root.selectedSlot * (root.thumbnailWidth + root.workspaceSpacing)) - (root.thumbnailWidth / 2))
            
            Behavior on x {
                NumberAnimation { 
                    duration: Lattice.slow
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Lattice.decelerate
                }
            }

            Row {
                id: workspaceRow
                spacing: root.workspaceSpacing

                Repeater {
                    id: desks
                    model: root.cachedWorkspaces

                    WorkspaceThumbnail {
                        required property var modelData
                        required property int index

                        workspace: modelData
                        workspaceIndex: index
                        thumbnailWidth: root.thumbnailWidth
                        thumbnailHeight: root.thumbnailHeight
                        labelHeight: root.labelHeight
                        labelSpacing: root.labelSpacing
                        isActive: modelData.is_active || modelData.is_focused
                        isSelected: index === root.selectedSlot
                        isDragTarget: root.dragTargetWorkspace === modelData.idx
                        isLastEmpty: {
                            if (root.isJay) return false
                            const isLast = index === root.cachedWorkspaces.length - 1
                            if (!isLast) return false
                            return !root.cachedWindowItems.some(w => w.workspaceSlot === index)
                        }
                        isEmpty: !root.isJay && !root.cachedWindowItems.some(w => w.workspaceSlot === index)
                        
                        // Centered mode properties
                        viewMode: root.viewMode
                        distanceFromSelected: Math.abs(index - root.selectedSlot)
                        relativePosition: index - root.selectedSlot

                        onClicked: {
                            if (index !== root.selectedSlot) {
                                root.selectedSlot = index
                            }
                        }
                        onDragEntered: root.dragTargetWorkspace = modelData.idx
                        onWorkspaceRenamed: function(wsIdx, newName) {
                            root.renameWorkspace(wsIdx, newName)
                        }
                        onCloseRequested: root.closeEmptyWorkspace(modelData.idx)
                        onNamingLeft: root.forceActiveFocus()
                    }
                }
            }

            // New workspace drop zone (appears at right edge when dragging)
            Item {
                id: newWorkspaceZone
                visible: root.isDragging
                anchors.left: workspaceRow.right
                anchors.leftMargin: root.workspaceSpacing / 2
                anchors.top: workspaceRow.top
                anchors.topMargin: root.labelHeight + root.labelSpacing
                width: Math.round(root.thumbnailWidth * 0.6)
                height: root.thumbnailHeight
                opacity: newWsDropArea.containsDrag ? 1 : 0.6
                
                Behavior on opacity { 
                    NumberAnimation { 
                        duration: Lattice.brisk
                        easing.type: Easing.OutQuad
                    } 
                }
                
                LSurface {
                    anchors.fill: parent
                    level: "sheet"
                    elevation: 0
                    radius: Lattice.radiusPanel
                }
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 1
                    radius: Lattice.radiusPanel - 1
                    color: newWsDropArea.containsDrag ? Lattice.accentQuietHover : "transparent"
                    Behavior on color { ColorAnimation { duration: Lattice.quick } }
                }
                Column {
                    anchors.centerIn: parent
                    spacing: Lattice.space3
                    LIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        name: "add"
                        size: Lattice.s(24)
                        color: newWsDropArea.containsDrag ? Lattice.accentText : Lattice.textSecondary
                    }
                    LText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Translation.tr("New desktop")
                        color: newWsDropArea.containsDrag ? Lattice.accentText : Lattice.textSecondary
                    }
                }

                DropArea {
                    id: newWsDropArea
                    anchors.fill: parent
                    onEntered: {
                        // Signal to create new workspace
                        root.dragTargetWorkspace = -999  // Special value for "new workspace"
                    }
                }
            }

            Item {
                id: windowSpace
                anchors.left: workspaceRow.left
                anchors.top: workspaceRow.top
                anchors.topMargin: root.labelHeight + root.labelSpacing
                width: workspaceRow.width
                height: root.thumbnailHeight
                z: 10

                // Keyed by window: a refresh moves thumbnails instead of rebuilding them, so their live pictures keep
                // their compositor sessions.
                Repeater {
                    model: ScriptModel {
                        values: root.searchQuery.length > 0 ? root.filteredWindowItems : root.cachedWindowItems
                        objectProp: "id"
                    }

                    WindowThumbnail {
                        required property var modelData
                        required property int index

                        windowData: modelData.window
                        workspaceSlot: modelData.workspaceSlot
                        indexInWorkspace: modelData.indexInWorkspace
                        totalInWorkspace: modelData.totalInWorkspace
                        thumbnailWidth: root.thumbnailWidth
                        thumbnailHeight: root.thumbnailHeight
                        workspaceSpacing: root.workspaceSpacing
                        steps: root.isCenteredMode ? Math.abs(modelData.workspaceSlot - root.selectedSlot) : 0
                        screenWidth: root.screenWidth
                        
                        proportion: modelData.proportion ?? 1
                        proportionOffset: modelData.proportionOffset ?? 0
                        tileWidth: modelData.tileWidth ?? 0
                        
                        previewTotalInWorkspace: root.previewCounts[modelData.workspaceSlot] ?? modelData.totalInWorkspace
                        
                        // Keyboard focus highlight - different logic for search mode
                        isKeyboardFocused: root.searchQuery.length > 0 ? 
                            (index === root.focusedWindowIndex) :
                            (modelData.workspaceSlot === root.selectedSlot && 
                             root.focusedWindowIndex >= 0 && 
                             modelData.indexInWorkspace === root.focusedWindowIndex)
                        
                        // Search highlight
                        searchQuery: root.searchQuery

                        onDragStarted: function(wsIdx, windowId) {
                            root.isDragging = true
                            root.draggingFromWorkspace = wsIdx
                            root.draggingWindowId = windowId
                        }
                        onDragCanceled: {
                            root.isDragging = false
                            root.draggingFromWorkspace = -1
                            root.dragTargetWorkspace = -1
                            root.draggingWindowId = -1
                            refreshTimer.restart()
                        }
                        onDragEnded: function() {
                            const fromWs = root.draggingFromWorkspace
                            const targetWs = root.dragTargetWorkspace
                            const windowId = modelData.window.id
                            
                            // Handle new workspace creation
                            if (targetWs === -999) {
                                root.moveWindowToNewWorkspace(windowId)
                                root.isDragging = false
                                root.draggingFromWorkspace = -1
                                root.dragTargetWorkspace = -1
                                root.draggingWindowId = -1
                                refreshTimer.interval = 300  // Longer delay for new ws
                                refreshTimer.start()
                                return
                            }
                            
                            const movedToOther = targetWs !== -1 && targetWs !== fromWs
                            
                            if (movedToOther) {
                                root.moveWindowToWorkspace(windowId, targetWs)
                            }
                            
                            root.isDragging = false
                            root.draggingFromWorkspace = -1
                            root.dragTargetWorkspace = -1
                            root.draggingWindowId = -1
                            
                            refreshTimer.interval = 150
                            refreshTimer.restart()
                        }
                        onFocusRequested: function(slot) {
                            root.selectedSlot = slot
                        }
                    }
                }
            }
        }
    }
    
    LSurface {
        id: searchBar
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.topMargin: -Lattice.s(72)
        width: Lattice.s(360)
        height: Lattice.rowHeight
        level: "sheet"
        elevation: 18
        radius: Lattice.radiusCard

        LIcon {
            id: searchGlyph
            x: Lattice.space4
            anchors.verticalCenter: parent.verticalCenter
            name: "search"
            color: root.searchQuery.length > 0 ? Lattice.accentText : Lattice.textSecondary
        }
        LText {
            anchors.left: searchGlyph.right
            anchors.leftMargin: Lattice.space3
            anchors.right: searchCount.visible ? searchCount.left : parent.right
            anchors.rightMargin: Lattice.space4
            anchors.verticalCenter: parent.verticalCenter
            text: root.searchQuery.length > 0 ? root.searchQuery : Translation.tr("Type to search")
            color: root.searchQuery.length > 0 ? Lattice.text : Lattice.textTertiary
            elide: Text.ElideLeft
        }
        LBadge {
            id: searchCount
            visible: root.searchQuery.length > 0
            anchors.right: parent.right
            anchors.rightMargin: Lattice.space4
            anchors.verticalCenter: parent.verticalCenter
            count: root.filteredWindowItems.length
            tone: root.filteredWindowItems.length > 0 ? Lattice.accent : Lattice.critical
        }
        Rectangle {
            visible: root.searchQuery.length > 0
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: Lattice.radiusCard; rightMargin: Lattice.radiusCard }
            height: 2
            radius: 1
            color: Lattice.accent
        }
    }

    LSurface {
        id: hintsBar
        anchors.bottom: dotsRow.top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: Lattice.space4
        width: hints.width + 2 * Lattice.space5
        height: root.hintsHeight
        level: "sheet"
        elevation: 0
        radius: Lattice.radiusCard

        Row {
            id: hints
            anchors.centerIn: parent
            spacing: Lattice.space6
            KeyHint { keyLabel: "←→"; actionLabel: Translation.tr("Desktops") }
            KeyHint { keyLabel: "Tab"; actionLabel: Translation.tr("Windows") }
            KeyHint { keyLabel: "Enter"; actionLabel: Translation.tr("Open") }
            KeyHint { keyLabel: "Del"; actionLabel: Translation.tr("Close") }
            KeyHint { visible: !root.isJay; keyLabel: "F2"; actionLabel: Translation.tr("Rename") }
        }
    }

    component KeyHint: Row {
        id: hint
        property string keyLabel: ""
        property string actionLabel: ""
        spacing: Lattice.space3

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(height, keyText.implicitWidth + Lattice.space4)
            height: Lattice.s(22)
            radius: Lattice.radiusSmall
            color: Lattice.fill
            border.width: 1
            border.color: Lattice.strokeControl
            LText {
                id: keyText
                anchors.centerIn: parent
                text: hint.keyLabel
                kind: "caption"
                strong: true
            }
        }
        LText {
            anchors.verticalCenter: parent.verticalCenter
            text: hint.actionLabel
            kind: "caption"
            color: Lattice.textSecondary
        }
    }

    Row {
        id: dotsRow
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Lattice.space2

        Repeater {
            model: root.cachedWorkspaces

            Item {
                id: dot
                required property var modelData
                required property int index
                readonly property bool isSelected: dot.index === root.selectedSlot
                readonly property bool isActive: dot.modelData.is_active || dot.modelData.is_focused

                width: mark.width + Lattice.space2
                height: root.dotsHeight

                Rectangle {
                    id: mark
                    anchors.centerIn: parent
                    width: dot.isSelected ? Lattice.s(24) : Lattice.s(8)
                    height: Lattice.s(4)
                    radius: Lattice.radiusIndicator
                    color: dot.isActive ? Lattice.accent : dot.isSelected ? Lattice.text : Lattice.strong
                    Behavior on width { NumberAnimation { duration: Lattice.brisk; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: Lattice.quick } }
                }

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -4
                    onClicked: root.selectedSlot = dot.index
                }
            }
        }
    }
}
