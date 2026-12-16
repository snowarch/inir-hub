pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.silknir.core

// Native Silksong desktop right-click context menu injected via plugin.json parts.desktopMenu.
// Satisfies Background.qml's FamilyPart contract (active, requestOpen(), close(), anchorItem, screenName, wallpaperPath)
// with zero GPU effects, zero idle windows (Loader active: false at rest) and full keyboard navigation.
Loader {
    id: root

    property Item anchorItem: null
    property string screenName: ""
    property string wallpaperPath: ""
    property var shownEntries: []

    active: false

    function _buildEntries(): var {
        if (GlobalStates.widgetEditMode) {
            const snap = Boolean(Config.getNestedValue("background.widgets.editGrid.snap", true))
            const gridSize = Number(Config.getNestedValue("background.widgets.editGrid.size", 32))
            return [
                {
                    text: snap ? Translation.tr("Disable grid snap") : Translation.tr("Enable grid snap"),
                    iconName: "grid_on",
                    detail: snap ? Translation.tr("On") : Translation.tr("Off"),
                    action: () => Config.setNestedValue("background.widgets.editGrid.snap", !snap)
                },
                {
                    text: Translation.tr("Grid size"),
                    iconName: "grid_4x4",
                    detail: gridSize + " px",
                    action: () => {
                        const sizes = [16, 32, 48, 64]
                        const idx = sizes.indexOf(gridSize)
                        Config.setNestedValue("background.widgets.editGrid.size", sizes[(idx + 1) % sizes.length])
                    }
                },
                {
                    text: Translation.tr("Reset widget positions"),
                    iconName: "restart_alt",
                    action: () => {
                        if (root.screenName.length > 0)
                            DesktopWidgetLayout.clearOutput(root.screenName)
                        DesktopWidgetLayout.setLayerOrder([])
                    }
                },
                { type: "separator" },
                {
                    text: Translation.tr("Done editing"),
                    iconName: "check",
                    accent: true,
                    action: () => {
                        GlobalStates.widgetSearchOpen = false
                        GlobalStates.setWidgetEditMode(false)
                    }
                }
            ]
        }

        return [
            {
                text: Translation.tr("Change wallpaper"),
                iconName: "wallpaper",
                action: () => SilkState.open("wallpapers")
            },
            {
                text: Translation.tr("Edit widgets"),
                iconName: "widgets",
                action: () => {
                    SilkState.editModeTab = "widgets"
                    SilkState.open("widgets")
                }
            },
            {
                text: Translation.tr("Edit bars"),
                iconName: "view_agenda",
                action: () => {
                    SilkState.editModeTab = "bars"
                    SilkState.open("widgets")
                }
            },
            {
                text: Translation.tr("App drawer"),
                iconName: "apps",
                action: () => SilkState.open("drawer")
            },
            {
                text: Translation.tr("Quick panel"),
                iconName: "tune",
                action: () => SilkState.open("utilities")
            },
            {
                text: Translation.tr("Clipboard"),
                iconName: "content_paste",
                action: () => { GlobalStates.clipboardOpen = true }
            },
            { type: "separator" },
            {
                text: Translation.tr("Settings"),
                iconName: "settings",
                action: () => SilkState.open("settings")
            },
            {
                text: Translation.tr("Lock Screen"),
                iconName: "lock",
                action: () => { GlobalStates.screenLocked = true }
            },
            {
                text: Translation.tr("Power"),
                iconName: "power_settings_new",
                danger: true,
                action: () => { GlobalStates.sessionOpen = true }
            }
        ]
    }

    function requestOpen(): void {
        if (!SilkState.worn || GlobalStates.screenLocked || !SilkConfig.desktopMenuEnabled)
            return
        if (GlobalStates.activeContextMenu && GlobalStates.activeContextMenu !== root)
            GlobalStates.activeContextMenu.active = false
        root.shownEntries = root._buildEntries()
        if (root.active) {
            root.active = false
            reopenTimer.restart()
            return
        }
        root.active = true
    }

    function close(): void {
        reopenTimer.stop()
        root.active = false
    }

    Timer {
        id: reopenTimer
        interval: 30
        repeat: false
        onTriggered: {
            if (SilkState.worn && !GlobalStates.screenLocked)
                root.active = true
        }
    }

    onActiveChanged: {
        if (root.active) {
            GlobalStates.activeContextMenu = root
            GlobalStates.activeContextMenuCount++
        } else {
            if (GlobalStates.activeContextMenu === root)
                GlobalStates.activeContextMenu = null
            GlobalStates.activeContextMenuCount = Math.max(0, GlobalStates.activeContextMenuCount - 1)
        }
    }

    Connections {
        target: root.active ? GlobalStates : null
        function onRegionSelectorOpenChanged(): void {
            if (GlobalStates.regionSelectorOpen) root.close()
        }
        function onScreenLockedChanged(): void {
            if (GlobalStates.screenLocked) root.close()
        }
    }

    Connections {
        target: root.active ? SilkState : null
        function onWornChanged(): void {
            if (!SilkState.worn) root.close()
        }
    }

    sourceComponent: PanelWindow {
        id: popup

        readonly property var anchorWindow: root.anchorItem?.QsWindow?.window ?? null
        screen: popup.anchorWindow?.screen ?? SilkState.targetScreen ?? Quickshell.screens[0] ?? null
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: 0
        WlrLayershell.namespace: "quickshell:silknir-desktop-menu"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: PolkitService.active ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive

        anchors { top: true; bottom: true; left: true; right: true }

        readonly property point anchorPoint: {
            void (popup.width + popup.height)
            if (!root.anchorItem)
                return Qt.point(Math.round(popup.width / 2), Math.round(popup.height / 2))
            const mapped = root.anchorItem.mapToItem(null, 0, 0)
            return Qt.point(Math.round(mapped.x), Math.round(mapped.y))
        }

        readonly property int cardWidth: 236
        readonly property int cardHeight: menuCol.implicitHeight + 20
        readonly property int safeX: Math.max(
            12,
            Math.min(
                Math.max(12, popup.width - popup.cardWidth - 12),
                (popup.anchorPoint.x + popup.cardWidth > popup.width - 12)
                    ? (popup.anchorPoint.x - popup.cardWidth)
                    : popup.anchorPoint.x
            )
        )
        readonly property int safeY: Math.max(
            12,
            Math.min(
                Math.max(12, popup.height - popup.cardHeight - 12),
                (popup.anchorPoint.y + popup.cardHeight > popup.height - 12)
                    ? (popup.anchorPoint.y - popup.cardHeight)
                    : popup.anchorPoint.y
            )
        )

        readonly property var focusableIndices: {
            const out = []
            const list = root.shownEntries ?? []
            for (let i = 0; i < list.length; i++) {
                if (list[i]?.type !== "separator" && list[i]?.enabled !== false)
                    out.push(i)
            }
            return out
        }

        property int selectedPos: -1
        readonly property int selectedEntryIdx: (popup.selectedPos >= 0 && popup.selectedPos < popup.focusableIndices.length)
            ? popup.focusableIndices[popup.selectedPos]
            : -1

        function step(delta: int): void {
            const count = popup.focusableIndices.length
            if (count <= 0) return
            if (popup.selectedPos < 0)
                popup.selectedPos = delta > 0 ? 0 : (count - 1)
            else
                popup.selectedPos = ((popup.selectedPos + delta) % count + count) % count
        }

        function runEntry(entry: var): void {
            const fn = entry?.action
            root.close()
            if (typeof fn === "function") fn()
        }

        Item {
            id: keyHost
            anchors.fill: parent
            focus: true
            Component.onCompleted: Qt.callLater(() => keyHost.forceActiveFocus())

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) {
                    root.close()
                    event.accepted = true
                } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab) {
                    popup.step(1)
                    event.accepted = true
                } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab) {
                    popup.step(-1)
                    event.accepted = true
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                    if (popup.selectedEntryIdx >= 0)
                        popup.runEntry(root.shownEntries[popup.selectedEntryIdx])
                    event.accepted = true
                }
            }
        }

        SilkPanelMotion {
            id: menuMotion
            open: popup.visible
            direction: "top"
            distanceScale: 0.65
            animateOnMount: true
        }

        // Click-outside dismiss
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onPressed: root.close()
        }

        Item {
            id: menuShell
            x: popup.safeX
            y: popup.safeY
            width: popup.cardWidth
            height: popup.cardHeight
            opacity: menuMotion.cardOpacity
            transform: [
                Translate { x: menuMotion.offsetX; y: menuMotion.offsetY },
                Scale {
                    origin.x: menuShell.width / 2
                    origin.y: 0
                    xScale: menuMotion.scaleX
                    yScale: menuMotion.scaleY
                }
            ]

            // Optional 2 px halo (off in eco / lowPower)
            Rectangle {
                anchors.fill: menuCard
                anchors.margins: -2
                visible: menuCard.visible && SilkConfig.haloEffective
                radius: menuCard.radius + 2
                color: "transparent"
                border.width: 2
                border.color: SilkStyle.colorHaloActive
            }

            Rectangle {
                id: menuCard
                anchors.fill: parent
                radius: SilkStyle.radiusCard
                color: SilkStyle.panelFill(SilkConfig.panelAlpha)
                border.width: 1
                border.color: SilkStyle.colorAmber
                clip: true

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onPressed: mouse => { mouse.accepted = true }
            }

            ColumnLayout {
                id: menuCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 10
                spacing: 3

                // Header
                RowLayout {
                    Layout.fillWidth: true
                    Layout.bottomMargin: 3
                    spacing: 6

                    Text {
                        text: "auto_awesome"
                        font.family: SilkStyle.fontIcon
                        font.pixelSize: SilkStyle.typeMeta
                        color: SilkStyle.colorAmber
                    }

                    Text {
                        Layout.fillWidth: true
                        text: GlobalStates.widgetEditMode
                            ? Translation.tr("WIDGET LAYOUT")
                            : Translation.tr("SILKNIR DESKTOP")
                        font.family: SilkStyle.fontDisplay
                        font.pixelSize: SilkStyle.typeMicro
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.0
                        color: SilkStyle.colorAmber
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    Layout.bottomMargin: 2
                    color: SilkStyle.colorThread
                }

                Repeater {
                    model: root.shownEntries

                    delegate: Loader {
                        id: rowLoader
                        required property var modelData
                        required property int index

                        Layout.fillWidth: true
                        sourceComponent: rowLoader.modelData?.type === "separator" ? sepComp : itemComp

                        Component {
                            id: sepComp
                            Item {
                                implicitHeight: 7
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    height: 1
                                    color: SilkStyle.colorThread
                                }
                            }
                        }

                        Component {
                            id: itemComp
                            Rectangle {
                                id: rowRect
                                readonly property bool isDanger: Boolean(rowLoader.modelData?.danger)
                                readonly property bool isAccent: Boolean(rowLoader.modelData?.accent)
                                readonly property bool lit: popup.selectedEntryIdx === rowLoader.index || itemMouse.containsMouse
                                readonly property color accentCol: rowRect.isDanger ? SilkStyle.colorCrimson : SilkStyle.colorAmber

                                implicitHeight: 30
                                radius: SilkStyle.radiusChip
                                color: rowRect.lit
                                    ? ColorUtils.applyAlpha(rowRect.accentCol, 0.20)
                                    : "transparent"
                                border.width: 1
                                border.color: rowRect.lit ? rowRect.accentCol : "transparent"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    spacing: 8

                                    Text {
                                        text: String(rowLoader.modelData?.iconName ?? "")
                                        font.family: SilkStyle.fontIcon
                                        font.pixelSize: SilkStyle.typeMeta
                                        color: rowRect.isDanger
                                            ? SilkStyle.colorCrimson
                                            : ((rowRect.lit || rowRect.isAccent) ? SilkStyle.colorAmber : SilkStyle.colorMute)
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: String(rowLoader.modelData?.text ?? "")
                                        elide: Text.ElideRight
                                        font.family: SilkStyle.fontBody
                                        font.pixelSize: SilkStyle.typeFootnote
                                        font.weight: rowRect.lit ? Font.DemiBold : Font.Normal
                                        color: rowRect.isDanger
                                            ? SilkStyle.colorCrimson
                                            : (rowRect.lit ? SilkStyle.colorSilk : SilkStyle.colorBone)
                                    }

                                    Text {
                                        visible: String(rowLoader.modelData?.detail ?? "").length > 0
                                        text: String(rowLoader.modelData?.detail ?? "")
                                        font.family: SilkStyle.fontMono
                                        font.pixelSize: SilkStyle.typeMicro
                                        color: SilkStyle.colorMute
                                    }
                                }

                                MouseArea {
                                    id: itemMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: {
                                        const pos = popup.focusableIndices.indexOf(rowLoader.index)
                                        if (pos >= 0) popup.selectedPos = pos
                                    }
                                    onClicked: popup.runEntry(rowLoader.modelData)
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
