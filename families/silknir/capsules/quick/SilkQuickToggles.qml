pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.silknir.core

// Quick Toggles section for SiLKNiR Quick Panel.
// GameMode, DND, Night Light, Keep Awake, Silk Eco, Wallpapers, Widgets master + quick widgets,
// HUD mode (free/dodge/reserve) and widget position reset.
Rectangle {
    id: root

    property var targetScreen: null

    readonly property string outputName: String(root.targetScreen?.name ?? SilkState.targetScreen?.name ?? "")

    function widgetOn(key: string): bool {
        void Config.revision
        return DesktopWidgetLayout.enabled(root.outputName, key, false)
    }

    function toggleDesktopWidget(key: string): void {
        const next = !root.widgetOn(key)
        if (next && !SilkConfig.widgets)
            SilkConfig.setWidgets(true)
        DesktopWidgetLayout.setGloballyEnabled(key, next)
    }

    function cycleHudMode(): void {
        const order = ["free", "dodge", "reserve"]
        const idx = order.indexOf(SilkConfig.barOverlapMode)
        SilkState.setBarOverlapMode(order[(idx + 1) % order.length])
    }

    function hudModeLabel(): string {
        if (SilkConfig.barOverlapMode === "free") return Translation.tr("Free")
        if (SilkConfig.barOverlapMode === "reserve") return Translation.tr("Reserve")
        return Translation.tr("Dodge")
    }

    function resetWidgetPositions(): void {
        if (root.outputName.length > 0)
            DesktopWidgetLayout.clearOutput(root.outputName)
        DesktopWidgetLayout.setLayerOrder([])
    }

    implicitHeight: togCol.implicitHeight + 16
    radius: SilkStyle.radiusRow
    color: SilkStyle.fillQuiet
    border.width: 1
    border.color: SilkStyle.colorThread

    ColumnLayout {
        id: togCol
        anchors.fill: parent
        anchors.margins: 8
        spacing: 6

        Text {
            text: Translation.tr("QUICK TOGGLES")
            font.family: SilkStyle.fontDisplay
            font.pixelSize: SilkStyle.typeMicro
            font.weight: Font.DemiBold
            font.letterSpacing: 1.0
            color: SilkStyle.colorAmber
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: 6
            rowSpacing: 6

            SilkQuickButton {
                Layout.fillWidth: true
                iconName: "sports_esports"
                label: Translation.tr("GameMode")
                valueText: GameMode.active ? Translation.tr("On") : Translation.tr("Off")
                active: GameMode.active
                activeAccent: SilkStyle.colorCrimson
                onTriggered: GameMode.toggle()
            }

            SilkQuickButton {
                Layout.fillWidth: true
                iconName: Notifications.silent ? "notifications_off" : "notifications"
                label: Translation.tr("Silent")
                valueText: Notifications.silent ? Translation.tr("On") : Translation.tr("Off")
                active: Notifications.silent
                activeAccent: SilkStyle.colorCrimson
                onTriggered: Notifications.toggleSilent()
            }

            SilkQuickButton {
                Layout.fillWidth: true
                iconName: "nightlight"
                label: Translation.tr("Night Light")
                valueText: Hyprsunset.active ? Translation.tr("On") : Translation.tr("Off")
                active: Hyprsunset.active
                activeAccent: SilkStyle.colorAmber
                onTriggered: Hyprsunset.toggle()
            }

            SilkQuickButton {
                Layout.fillWidth: true
                iconName: "coffee"
                label: Translation.tr("Keep Awake")
                valueText: Idle.inhibit ? Translation.tr("On") : Translation.tr("Off")
                active: Idle.inhibit
                activeAccent: SilkStyle.colorAmber
                onTriggered: Idle.toggleInhibit()
            }

            SilkQuickButton {
                Layout.fillWidth: true
                iconName: "wallpaper"
                label: Translation.tr("Wallpapers")
                active: SilkState.wallpapersOpen
                activeAccent: SilkStyle.colorAmber
                onTriggered: SilkState.open("wallpapers")
            }

            SilkQuickButton {
                Layout.fillWidth: true
                iconName: SilkConfig.ecoEffective ? "eco" : "auto_awesome"
                label: Translation.tr("Silk Eco")
                valueText: SilkConfig.ecoEffective ? Translation.tr("On") : Translation.tr("Off")
                active: SilkConfig.ecoEffective
                activeAccent: SilkStyle.colorMoss
                onTriggered: SilkConfig.setEco(!SilkConfig.eco)
            }

            SilkQuickButton {
                Layout.fillWidth: true
                iconName: "widgets"
                label: Translation.tr("Widgets")
                valueText: SilkConfig.widgets ? Translation.tr("On") : Translation.tr("Off")
                active: SilkConfig.widgets
                activeAccent: SilkStyle.colorMoss
                onTriggered: SilkConfig.setWidgets(!SilkConfig.widgets)
            }

            SilkQuickButton {
                Layout.fillWidth: true
                iconName: "view_quilt"
                label: Translation.tr("HUD")
                valueText: root.hudModeLabel()
                active: SilkConfig.barOverlapMode !== "free"
                activeAccent: SilkStyle.colorAmber
                onTriggered: root.cycleHudMode()
            }

            SilkQuickButton {
                Layout.fillWidth: true
                Layout.columnSpan: 2
                iconName: "dock_to_bottom"
                label: Translation.tr("Dock")
                valueText: (SilkConfig.dockToggleMode ? SilkState.dockOpen : SilkConfig.dockEnabled) ? Translation.tr("On") : Translation.tr("Off")
                active: SilkConfig.dockToggleMode ? SilkState.dockOpen : SilkConfig.dockEnabled
                activeAccent: SilkStyle.colorAmber
                onTriggered: SilkState.activateDock()
            }
        }

        // Quick desktop widget toggles + position reset
        RowLayout {
            visible: SilkConfig.quickShowWidgetShortcuts
            Layout.fillWidth: true
            spacing: 5

            SilkQuickButton {
                Layout.fillWidth: true
                label: Translation.tr("Clock")
                active: root.widgetOn("clock")
                activeAccent: SilkStyle.colorAmber
                onTriggered: root.toggleDesktopWidget("clock")
            }

            SilkQuickButton {
                Layout.fillWidth: true
                label: Translation.tr("Weather")
                active: root.widgetOn("weather")
                activeAccent: SilkStyle.colorAmber
                onTriggered: root.toggleDesktopWidget("weather")
            }

            SilkQuickButton {
                Layout.fillWidth: true
                label: Translation.tr("Media")
                active: root.widgetOn("mediaControls")
                activeAccent: SilkStyle.colorAmber
                onTriggered: root.toggleDesktopWidget("mediaControls")
            }

            SilkQuickButton {
                iconName: "restart_alt"
                label: Translation.tr("Reset")
                onTriggered: root.resetWidgetPositions()
            }
        }
    }
}
