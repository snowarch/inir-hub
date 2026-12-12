pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.waffle.looks
import qs.modules.waffle.settings

WSettingsPage {
    id: root
    settingsPageIndex: 29
    pageTitle: Translation.tr("Time & language")
    pageIcon: "clock"
    pageDescription: Translation.tr("Clock, language and calendar")

    WSettingsCard {
        title: Translation.tr("Time & Language")
        icon: "globe-search"

        WSettingsSwitch {
            label: Translation.tr("Show seconds")
            icon: "timer"
            description: Translation.tr("Display seconds in clock")
            checked: Config.options?.time?.secondPrecision ?? false
            onToggled: checked => Config.setNestedValue("time.secondPrecision", checked)
        }

        WSettingsTextField {
            label: Translation.tr("Long date format")
            icon: "schedule"
            description: Translation.tr("Used by clocks and full date labels. Example: dddd, MMMM dd")
            placeholderText: Translation.tr("e.g. dddd, MMMM dd")
            text: Config.options?.time?.dateFormat ?? "ddd, dd/MM"
            onTextEdited: newText => Config.setNestedValue("time.dateFormat", newText)
        }

        WSettingsTextField {
            label: Translation.tr("Short date format")
            icon: "schedule"
            description: Translation.tr("Used by compact date surfaces. Example: dd/MM")
            placeholderText: Translation.tr("e.g. dd/MM")
            text: Config.options?.time?.shortDateFormat ?? "dd/MM"
            onTextEdited: newText => Config.setNestedValue("time.shortDateFormat", newText)
        }

        WSettingsDropdown {
            label: Translation.tr("Language")
            icon: "globe-search"
            currentValue: Config.options?.language?.ui ?? "auto"
            options: [
                { value: "auto", displayName: Translation.tr("Auto") },
                ...Translation.allAvailableLanguages.map(lang => ({
                    value: lang,
                    displayName: Translation.languageDisplayName(lang)
                }))
            ]
            onSelected: newValue => Config.setNestedValue("language.ui", newValue)
        }
    }

    WSettingsCard {
        title: Translation.tr("Calendar")
        icon: "schedule"

        WSettingsSwitch {
            label: Translation.tr("External calendar sync")
            icon: "arrow-sync"
            description: Translation.tr("Sync events from external ICS/iCal URLs (Google Calendar, Outlook, etc.)")
            checked: Config.options?.calendar?.externalSync?.enable ?? false
            onToggled: checked => Config.setNestedValue("calendar.externalSync.enable", checked)
        }

        WSettingsSpinBox {
            label: Translation.tr("Refresh interval")
            icon: "arrow-clockwise"
            description: Translation.tr("Minutes between calendar fetches")
            value: Config.options?.calendar?.externalSync?.refreshMinutes ?? 15
            from: 5
            to: 120
            stepSize: 5
            onValueChanged: Config.setNestedValue("calendar.externalSync.refreshMinutes", value)
            enabled: Config.options?.calendar?.externalSync?.enable ?? false
        }

        WSettingsSwitch {
            label: Translation.tr("Show upcoming events")
            icon: "list"
            description: Translation.tr("Display upcoming events below the calendar")
            checked: Config.options?.calendar?.showUpcoming ?? true
            onToggled: checked => Config.setNestedValue("calendar.showUpcoming", checked)
        }

        WSettingsSpinBox {
            label: Translation.tr("Upcoming days")
            icon: "timer"
            description: Translation.tr("How many days ahead to show")
            value: Config.options?.calendar?.upcomingDays ?? 3
            from: 1
            to: 14
            stepSize: 1
            onValueChanged: Config.setNestedValue("calendar.upcomingDays", value)
        }
    }
}
