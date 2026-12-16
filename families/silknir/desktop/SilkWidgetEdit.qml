pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.shared.background.widgets
import qs.modules.silknir.core

// On-demand desktop widget editor sidebar for SiLKNiR.
// Exposes the full iNiR built-in + custom widget catalog with search & category filters,
// strict panel-only Region mask so desktop widgets stay directly draggable, and 0 cost for disabled widgets.
Scope {
    id: root

    property string searchQuery: ""
    property string activeCategory: "all"
    property var _sessionSnapshot: null
    property bool _canUndo: false

    function _captureSnapshot(outputName: string): void {
        const allEnables = JSON.parse(JSON.stringify(DesktopWidgetLayout.familyEnables ?? []))
        const outLayouts = JSON.parse(JSON.stringify(Config.options?.background?.widgets?.layouts ?? ({})))
        root._sessionSnapshot = {
            outputName: outputName,
            topSegments: SilkConfig.topSegments.slice(),
            bottomSegments: SilkConfig.bottomSegments.slice(),
            barTopEnabled: SilkConfig.barTopEnabled,
            barBottomEnabled: SilkConfig.barBottomEnabled,
            topBarAlign: SilkConfig.topBarAlign,
            bottomBarAlign: SilkConfig.bottomBarAlign,
            familyEnables: allEnables,
            layouts: outLayouts
        }
        root._canUndo = true
    }

    function undoSession(): void {
        const snap = root._sessionSnapshot
        if (!snap) return
        SilkConfig.setValue("topSegments", snap.topSegments)
        SilkConfig.setValue("bottomSegments", snap.bottomSegments)
        SilkConfig.setValue("barTopEnabled", snap.barTopEnabled)
        SilkConfig.setValue("barBottomEnabled", snap.barBottomEnabled)
        SilkConfig.setValue("topBarAlign", snap.topBarAlign)
        SilkConfig.setValue("bottomBarAlign", snap.bottomBarAlign)
        Config.setNestedValue(DesktopWidgetLayout.familyEnablesPath, snap.familyEnables)
        Config.setNestedValue("background.widgets.layouts", snap.layouts)
    }

    function resetActiveTab(outputName: string): void {
        if (SilkState.editModeTab === "bars") {
            SilkConfig.resetSection(["barTopEnabled", "barBottomEnabled", "topBarAlign", "bottomBarAlign", "topSegments", "bottomSegments"])
            return
        }
        root.resetPositions(outputName)
    }

    readonly property var catalogEntries: {
        void Config.revision
        const q = root.searchQuery.trim().toLowerCase()
        const cat = root.activeCategory
        const out = []

        const builtIn = DesktopWidgetRegistry.entries ?? []
        for (let i = 0; i < builtIn.length; i++) {
            const entry = builtIn[i]
            const key = String(entry?.key ?? "")
            if (key.length === 0 || !DesktopWidgetRegistry.offered(key, "silknir"))
                continue
            const entryCat = DesktopWidgetRegistry.categoryOf(key)
            if (cat !== "all" && cat !== entryCat)
                continue
            const label = Translation.tr(String(entry?.name ?? key))
            const grp = String(entry?.group ?? "desktop")
            const kw = String(entry?.keywords ?? "")
            if (q.length > 0 && !label.toLowerCase().includes(q) && !key.toLowerCase().includes(q)
                    && !grp.toLowerCase().includes(q) && !kw.toLowerCase().includes(q))
                continue
            out.push({
                key: key,
                name: label,
                group: grp,
                iconName: DesktopWidgetRegistry.glyph(key),
                category: entryCat
            })
        }

        const customList = CustomWidgets.widgets ?? []
        for (let i = 0; i < customList.length; i++) {
            const cw = customList[i]
            const cid = String(cw?.id ?? "")
            if (cid.length === 0) continue
            if (cat !== "all" && cat !== "custom")
                continue
            const label = String(cw?.name ?? cid)
            if (q.length > 0 && !label.toLowerCase().includes(q) && !cid.toLowerCase().includes(q))
                continue
            out.push({
                key: "custom." + cid,
                name: label,
                group: Translation.tr("Custom"),
                iconName: "extension",
                category: "custom"
            })
        }
        return out
    }

    function isWidgetEnabled(outputName: string, key: string): bool {
        void Config.revision
        return DesktopWidgetLayout.enabled(outputName, key, false)
    }

    function toggleWidget(outputName: string, key: string): void {
        const next = !root.isWidgetEnabled(outputName, key)
        if (next && !SilkConfig.widgets)
            SilkConfig.setWidgets(true)
        DesktopWidgetLayout.setGloballyEnabled(key, next)
    }

    function resetPositions(outputName: string): void {
        if (outputName.length > 0)
            DesktopWidgetLayout.clearOutput(outputName)
        DesktopWidgetLayout.setLayerOrder([])
    }

    function closeEditMode(): void {
        root.searchQuery = ""
        root.activeCategory = "all"
        GlobalStates.widgetSearchOpen = false
        GlobalStates.widgetEditMode = false
        GlobalStates.selectedDesktopWidget = ""
        if (SilkState.activeSurface === "widgets")
            SilkState.close("widgets")
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: screenScope
            required property ShellScreen modelData

            readonly property string screenName: screenScope.modelData?.name ?? ""
            readonly property bool isTargetScreen: (SilkState.targetScreen?.name ?? "") === screenScope.screenName
                || Quickshell.screens.length === 1
            readonly property bool open: SilkState.worn
                && GlobalStates.widgetEditMode
                && !GlobalStates.screenLocked
                && screenScope.isTargetScreen

            onOpenChanged: {
                if (screenScope.open)
                    root._captureSnapshot(screenScope.screenName)
                else
                    root._canUndo = false
            }

            readonly property string selectedRaw: String(GlobalStates.selectedDesktopWidget ?? "")
            readonly property int sepIdx: screenScope.selectedRaw.indexOf("::")
            readonly property string selectedOutput: screenScope.sepIdx > 0
                ? screenScope.selectedRaw.slice(0, screenScope.sepIdx)
                : screenScope.screenName
            readonly property string selectedKey: screenScope.sepIdx > 0
                ? screenScope.selectedRaw.slice(screenScope.sepIdx + 2)
                : ""
            readonly property var selectedSizes: screenScope.selectedKey.length > 0
                ? (DesktopWidgetRegistry.sizesOf(screenScope.selectedKey) ?? [])
                : []
            readonly property string selectedSizeClass: {
                void Config.revision
                if (screenScope.selectedKey.length === 0) return ""
                return String(DesktopWidgetLayout.value(screenScope.selectedOutput, screenScope.selectedKey, "sizeClass", "medium"))
            }
            readonly property real selectedScale: {
                void Config.revision
                if (screenScope.selectedKey.length === 0) return 100
                const raw = Number(DesktopWidgetLayout.value(screenScope.selectedOutput, screenScope.selectedKey, "widgetScale", 100))
                return Number.isFinite(raw) ? (raw <= 4 ? Math.round(raw * 100) : raw) : 100
            }
            readonly property bool selectedLocked: {
                void Config.revision
                if (screenScope.selectedKey.length === 0) return false
                return Boolean(DesktopWidgetLayout.value(screenScope.selectedOutput, screenScope.selectedKey, "locked", false))
            }
            readonly property bool selectedPlated: {
                void Config.revision
                if (screenScope.selectedKey.length === 0) return false
                return Boolean(DesktopWidgetLayout.value(screenScope.selectedOutput, screenScope.selectedKey, "showBackground", true))
            }
            readonly property bool selectedBordered: {
                void Config.revision
                if (screenScope.selectedKey.length === 0) return false
                return Boolean(DesktopWidgetLayout.value(screenScope.selectedOutput, screenScope.selectedKey, "showBorder", true))
            }

            LazyLoader {
                active: screenScope.isTargetScreen

                PanelWindow {
                    id: editWin
                    screen: screenScope.modelData
                    color: "transparent"

                    WlrLayershell.namespace: "quickshell:silknir-widget-edit"
                    WlrLayershell.layer: WlrLayer.Overlay
                    WlrLayershell.keyboardFocus: (screenScope.open && !PolkitService.active)
                        ? WlrKeyboardFocus.OnDemand
                        : WlrKeyboardFocus.None
                    exclusionMode: ExclusionMode.Ignore
                    exclusiveZone: 0

                    anchors { top: true; bottom: true; right: true }

                    implicitWidth: 332 + SilkStyle.overlayMarginHorizontal + 8

                    Region { id: emptyRegion }
                    Region { id: editRegion; item: editShell }
                    mask: screenScope.open ? editRegion : emptyRegion

                    Item {
                        id: editRoot
                        anchors.fill: parent
                        visible: screenScope.open

                        SilkPanelMotion {
                            id: editMotion
                            open: screenScope.open
                            direction: "right"
                        }

                        Shortcut {
                            sequence: "Escape"
                            enabled: screenScope.open
                            onActivated: root.closeEditMode()
                        }

                        Item {
                            id: editShell
                            anchors.fill: parent
                            anchors.topMargin: SilkStyle.overlayMarginVertical
                            anchors.bottomMargin: SilkStyle.overlayMarginVertical
                            anchors.rightMargin: SilkStyle.overlayMarginHorizontal
                            anchors.leftMargin: 6
                            opacity: editMotion.cardOpacity
                            transform: [
                                Translate { x: editMotion.offsetX; y: editMotion.offsetY },
                                Scale {
                                    origin.x: editShell.width
                                    origin.y: editShell.height / 2
                                    xScale: editMotion.scaleX
                                    yScale: editMotion.scaleY
                                }
                            ]

                            Rectangle {
                                anchors.fill: editCard
                                anchors.margins: -2
                                visible: editCard.visible && SilkConfig.haloEffective
                                radius: editCard.radius + 2
                                color: "transparent"
                                border.width: 2
                                border.color: SilkStyle.colorHaloActive
                            }

                            Rectangle {
                                id: editCard
                                anchors.fill: parent
                                radius: SilkStyle.radiusPanel
                                clip: true
                                color: SilkStyle.panelFill(SilkConfig.panelAlpha)
                                border.width: 1
                                border.color: SilkStyle.colorAmber

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 8

                                    // Header
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Text {
                                            text: "widgets"
                                            font.family: SilkStyle.fontIcon
                                            font.pixelSize: SilkStyle.typeTitle
                                            color: SilkStyle.colorAmber
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1

                                            Text {
                                                text: SilkState.editModeTab === "bars"
                                                    ? Translation.tr("Edit bars")
                                                    : Translation.tr("Edit widgets")
                                                font.family: SilkStyle.fontDisplay
                                                font.pixelSize: SilkStyle.typeLabel
                                                font.weight: Font.DemiBold
                                                color: SilkStyle.colorSilk
                                            }

                                            Text {
                                                text: SilkState.editModeTab === "bars"
                                                    ? Translation.tr("Live segments & layout")
                                                    : (String(root.catalogEntries.length) + " " + Translation.tr("available"))
                                                font.family: SilkStyle.fontMono
                                                font.pixelSize: SilkStyle.typeMicro
                                                color: SilkStyle.colorMute
                                            }
                                        }

                                        // Session Undo button
                                        Rectangle {
                                            visible: root._canUndo
                                            implicitWidth: 28
                                            implicitHeight: 26
                                            radius: SilkStyle.radiusChip
                                            color: undoMouse.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
                                            border.width: 1
                                            border.color: SilkStyle.colorThread

                                            Text {
                                                anchors.centerIn: parent
                                                text: "undo"
                                                font.family: SilkStyle.fontIcon
                                                font.pixelSize: SilkStyle.typeMeta
                                                color: SilkStyle.colorAmber
                                            }

                                            MouseArea {
                                                id: undoMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.undoSession()
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: 28
                                            implicitHeight: 26
                                            radius: SilkStyle.radiusChip
                                            color: resetMouse.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
                                            border.width: 1
                                            border.color: SilkStyle.colorThread

                                            Text {
                                                anchors.centerIn: parent
                                                text: "restart_alt"
                                                font.family: SilkStyle.fontIcon
                                                font.pixelSize: SilkStyle.typeMeta
                                                color: SilkStyle.colorBone
                                            }

                                            MouseArea {
                                                id: resetMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.resetActiveTab(screenScope.screenName)
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: doneLabel.implicitWidth + 16
                                            implicitHeight: 26
                                            radius: SilkStyle.radiusChip
                                            color: doneMouse.containsMouse ? SilkStyle.fillActive : SilkStyle.fillHover
                                            border.width: 1
                                            border.color: SilkStyle.colorAmber

                                            Text {
                                                id: doneLabel
                                                anchors.centerIn: parent
                                                text: Translation.tr("Done")
                                                font.family: SilkStyle.fontBody
                                                font.pixelSize: SilkStyle.typeFootnote
                                                font.weight: Font.DemiBold
                                                color: SilkStyle.colorSilk
                                            }

                                            MouseArea {
                                                id: doneMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.closeEditMode()
                                            }
                                        }
                                    }

                                    // Live Edit Mode tabs: Widgets vs Bars
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Repeater {
                                            model: [
                                                { id: "widgets", icon: "widgets", label: Translation.tr("Widgets") },
                                                { id: "bars", icon: "view_agenda", label: Translation.tr("Bars") }
                                            ]
                                            delegate: Rectangle {
                                                id: modeTab
                                                required property var modelData
                                                readonly property bool active: SilkState.editModeTab === modeTab.modelData.id
                                                Layout.fillWidth: true
                                                implicitHeight: 26
                                                radius: SilkStyle.radiusChip
                                                color: modeTab.active ? SilkStyle.fillActive : SilkStyle.fillQuiet
                                                border.width: 1
                                                border.color: modeTab.active ? SilkStyle.colorAmber : SilkStyle.colorThread
                                                Row {
                                                    anchors.centerIn: parent
                                                    spacing: 5
                                                    Text { text: modeTab.modelData.icon; font.family: SilkStyle.fontIcon; font.pixelSize: SilkStyle.typeFootnote; color: modeTab.active ? SilkStyle.colorAmber : SilkStyle.colorMute; anchors.verticalCenter: parent.verticalCenter }
                                                    Text { text: modeTab.modelData.label; font.family: SilkStyle.fontBody; font.pixelSize: SilkStyle.typeFootnote; color: modeTab.active ? SilkStyle.colorSilk : SilkStyle.colorBone; anchors.verticalCenter: parent.verticalCenter }
                                                }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: SilkState.editModeTab = modeTab.modelData.id }
                                            }
                                        }
                                    }

                                    // Live Bars editor (lazy loaded when Bars tab is active)
                                    Loader {
                                        visible: SilkState.editModeTab === "bars"
                                        active: screenScope.open && SilkState.editModeTab === "bars"
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        Layout.minimumHeight: 0
                                        source: Qt.resolvedUrl("SilkBarLiveEditor.qml")
                                    }

                                    // Selected widget quick inspector
                                    SilkWidgetInspector {
                                        visible: SilkState.editModeTab === "widgets" && screenScope.selectedKey.length > 0
                                        Layout.fillWidth: true
                                        selectedOutput: screenScope.selectedOutput
                                        selectedKey: screenScope.selectedKey
                                        selectedSizes: screenScope.selectedSizes
                                        selectedSizeClass: screenScope.selectedSizeClass
                                        selectedScale: screenScope.selectedScale
                                        selectedLocked: screenScope.selectedLocked
                                        selectedPlated: screenScope.selectedPlated
                                        selectedBordered: screenScope.selectedBordered
                                    }

                                    // Filter + category chips + dynamic opacity + scrollable widget catalog
                                    SilkWidgetCatalogPane {
                                        visible: SilkState.editModeTab === "widgets"
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        Layout.minimumHeight: 0
                                        screenName: screenScope.screenName
                                        catalogEntries: root.catalogEntries
                                        searchQuery: root.searchQuery
                                        activeCategory: root.activeCategory
                                        onSearchQueryEdited: q => { root.searchQuery = q }
                                        onCategoryPicked: c => { root.activeCategory = c }
                                        onWidgetToggled: k => root.toggleWidget(screenScope.screenName, k)
                                        onEscapePressed: root.closeEditMode()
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
