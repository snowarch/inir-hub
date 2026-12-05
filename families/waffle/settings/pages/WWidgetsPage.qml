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
    pageTitle: Translation.tr("Desktop widgets")
    pageIcon: "board"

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
}
