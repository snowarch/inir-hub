pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.waffle.looks
import qs.modules.waffle.settings
import qs.modules.shared.background.widgets

WSettingsPage {
    id: root
    settingsPageIndex: 22
    pageTitle: Translation.tr("Widgets")
    pageIcon: "board"

    component BoardSwitch: WSettingsSwitch {
        id: row
        required property string option
        checked: {
            void Config.revision
            return Boolean(Config.getNestedValue("waffles.widgetsPanel." + row.option, true))
        }
        onToggled: value => Config.setNestedValue("waffles.widgetsPanel." + row.option, value)
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: heroContent.implicitHeight + Looks.dp(26)
        radius: Looks.settings.radiusLarge
        color: Looks.settings.card
        border.width: 1
        border.color: Looks.settings.cardStroke

        RowLayout {
            id: heroContent
            anchors.fill: parent
            anchors.margins: Looks.dp(13)
            spacing: Looks.dp(12)
            Rectangle {
                Layout.preferredWidth: Looks.dp(44)
                Layout.preferredHeight: width
                radius: Looks.radius.medium
                color: Qt.alpha(Looks.colors.accent, 0.14)
                FluentIcon {
                    anchors.centerIn: parent
                    icon: "board"
                    color: Looks.colors.accent
                    implicitSize: Looks.dp(23)
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Looks.dp(4)
                WText {
                    Layout.fillWidth: true
                    text: Translation.tr("Desktop widgets")
                    font.weight: Font.DemiBold
                    font.pixelSize: Looks.dp(16)
                    elide: Text.ElideRight
                }
                WText {
                    Layout.fillWidth: true
                    text: Translation.tr("Available") + "  ·  " + DesktopWidgetRegistry.entriesFor("waffle").length
                    color: Qt.alpha(Looks.colors.fg, 0.68)
                    elide: Text.ElideRight
                }
            }
            WButton {
                text: Translation.tr("Edit widgets")
                icon.name: "pen"
                colBackground: Looks.colors.accent
                colBackgroundHover: Looks.colors.accentHover
                colBackgroundActive: Looks.colors.accentActive
                colForeground: Looks.colors.accentFg
                onClicked: {
                    ShellExec.ipc("waffleDesktop", "arrange")
                    Qt.quit()
                }
            }
        }
    }
    WSettingsSection { title: Translation.tr("Desktop"); icon: "desktop" }
    WSettingsCard {
        WSettingsSwitch {
            label: Translation.tr("Desktop Clock")
            icon: "timer"
            checked: Config.options?.waffles?.background?.widgets?.clock?.enable ?? false
            onToggled: value => Config.setNestedValue("waffles.background.widgets.clock.enable", value)
        }
        WSettingsDropdown {
            label: Translation.tr("Clock style")
            icon: "timer"
            visible: Config.options?.waffles?.background?.widgets?.clock?.enable ?? false
            currentValue: Config.options?.waffles?.background?.widgets?.clock?.style ?? "hero"
            options: [
                { value: "hero", displayName: Translation.tr("Hero") },
                { value: "balanced", displayName: Translation.tr("Balanced") },
                { value: "minimal", displayName: Translation.tr("Minimal") },
                { value: "card", displayName: Translation.tr("Card") }
            ]
            onSelected: value => Config.setNestedValue("waffles.background.widgets.clock.style", value)
        }
        WSettingsSwitch {
            label: Translation.tr("Calendar")
            icon: "schedule"
            checked: Config.options?.waffles?.background?.widgets?.calendar?.enable ?? false
            onToggled: value => Config.setNestedValue("waffles.background.widgets.calendar.enable", value)
        }
        WSettingsSwitch {
            label: Translation.tr("Weather")
            icon: "weather-sunny"
            checked: Config.options?.waffles?.background?.widgets?.weather?.enable ?? false
            onToggled: value => Config.setNestedValue("waffles.background.widgets.weather.enable", value)
        }
    }
    WSettingsSection { title: Translation.tr("Today"); icon: "schedule" }
    WSettingsCard {
        WSettingsSwitch {
            label: Translation.tr("Compact")
            icon: "panel-left-contract"
            checked: Config.options?.waffles?.widgetsPanel?.compact ?? false
            onToggled: value => Config.setNestedValue("waffles.widgetsPanel.compact", value)
        }
        BoardSwitch { option: "showDateTime"; label: Translation.tr("Time"); icon: "timer" }
        BoardSwitch { option: "showWeather"; label: Translation.tr("Weather"); icon: "weather-sunny" }
        BoardSwitch { option: "showSystem"; label: Translation.tr("System"); icon: "desktop" }
        BoardSwitch { option: "showMedia"; label: Translation.tr("Media"); icon: "music-note-2" }
        BoardSwitch { option: "showCustom"; label: Translation.tr("Hub"); icon: "store-microsoft" }
    }
    WSettingsSection { title: Translation.tr("Shortcuts"); icon: "flash-on" }
    WSettingsCard {
        BoardSwitch { option: "showQuickActions"; label: Translation.tr("Quick actions"); icon: "flash-on" }
        BoardSwitch { option: "showColorScheme"; label: Translation.tr("Color Scheme"); icon: "paint-bucket" }
    }
}
