pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.services.deferred
import qs.modules.common
import qs.modules.waffle.looks
import qs.modules.waffle.settings

WSettingsPage {
    id: root
    settingsPageIndex: 32
    pageTitle: Translation.tr("Start")
    pageIcon: "start-here"
    pageDescription: Translation.tr("Layout, columns, labels and size")

    WSettingsCard {
        title: Translation.tr("Start Menu")
        icon: "start-here"

        WSettingsRow {
            visible: !(Config.options?.enabledPanels ?? []).includes("wStartMenu")
            label: Translation.tr("Module currently disabled")
            icon: "info"
            description: Translation.tr("Enable Start Menu in Modules to show it on the desktop.")
        }

        WSettingsDropdown {
            label: Translation.tr("Size preset")
            icon: "options"
            description: Translation.tr("Choose the start menu size")
            currentValue: Config.options?.waffles?.startMenu?.sizePreset ?? "normal"
            options: [
                { value: "mini", displayName: Translation.tr("Mini") },
                { value: "compact", displayName: Translation.tr("Compact") },
                { value: "normal", displayName: Translation.tr("Normal") },
                { value: "large", displayName: Translation.tr("Large") },
                { value: "wide", displayName: Translation.tr("Wide") }
            ]
            onSelected: newValue => Config.setNestedValue("waffles.startMenu.sizePreset", newValue)
        }

        WSettingsDropdown {
            label: Translation.tr("Layout")
            icon: "apps"
            currentValue: Config.options?.waffles?.startMenu?.layout ?? "balanced"
            options: [
                { value: "balanced", displayName: Translation.tr("Balanced") },
                { value: "pinned", displayName: Translation.tr("Pinned only") },
                { value: "apps", displayName: Translation.tr("All apps") }
            ]
            onSelected: value => Config.setNestedValue("waffles.startMenu.layout", value)
        }

        WSettingsSpinBox {
            label: Translation.tr("Columns")
            icon: "grid"
            from: 3; to: 8; stepSize: 1
            value: Config.options?.waffles?.startMenu?.columns ?? 6
            onValueChanged: Config.setNestedValue("waffles.startMenu.columns", value)
        }

        WSettingsSwitch {
            label: Translation.tr("Show labels")
            icon: "text-font"
            checked: Config.options?.waffles?.startMenu?.showLabels ?? true
            onToggled: value => Config.setNestedValue("waffles.startMenu.showLabels", value)
        }

        WSettingsSpinBox {
            label: Translation.tr("Text scale")
            icon: "auto"
            description: Translation.tr("Scale text in the start menu")
            suffix: "%"
            from: 80; to: 150; stepSize: 5
            value: Math.round((Config.options?.waffles?.startMenu?.scale ?? 1.0) * 100)
            onValueChanged: Config.setNestedValue("waffles.startMenu.scale", value / 100.0)
        }
    }
}
