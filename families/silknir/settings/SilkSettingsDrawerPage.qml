pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.silknir.core

// 6. Overview & Drawer page: SilkDrawer behavior toggles + shared iNiR search prefixes & engine URL.
ColumnLayout {
    id: root
    spacing: 10

    readonly property var searchCfg: { void Config.revision; return Config.options?.search ?? ({}) }
    readonly property var drawerKeys: [
        "drawerCloseOnLaunch", "drawerShowModeChips", "drawerShowFooterHints", "drawerShowDefaultApps"
    ]

    SilkSettingsControls { id: ctrl }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("APP DRAWER BEHAVIOR"))
            item.canReset = Qt.binding(() => SilkConfig.isSectionModified(root.drawerKeys))
            item.resetRequested.connect(() => SilkConfig.resetSection(root.drawerKeys))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.actionRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("App drawer"))
            item.subtitle = Qt.binding(() => Translation.tr("Open Silksong launcher and prefix search now"))
            item.buttonText = Qt.binding(() => Translation.tr("Open"))
            item.iconName = "apps"
            item.triggered.connect(() => SilkState.open("drawer"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Close drawer on launch"))
            item.subtitle = Qt.binding(() => Translation.tr("Dismiss SilkDrawer automatically after running an item"))
            item.checked = Qt.binding(() => SilkConfig.drawerCloseOnLaunch)
            item.modified = Qt.binding(() => SilkConfig.isModified("drawerCloseOnLaunch"))
            item.toggled.connect(() => SilkConfig.setValue("drawerCloseOnLaunch", !SilkConfig.drawerCloseOnLaunch))
            item.resetRequested.connect(() => SilkConfig.resetKey("drawerCloseOnLaunch"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Mode prefix chips"))
            item.subtitle = Qt.binding(() => Translation.tr("Show quick mode buttons for Apps, Clip, Emoji, Cmd and Web"))
            item.checked = Qt.binding(() => SilkConfig.drawerShowModeChips)
            item.modified = Qt.binding(() => SilkConfig.isModified("drawerShowModeChips"))
            item.toggled.connect(() => SilkConfig.setValue("drawerShowModeChips", !SilkConfig.drawerShowModeChips))
            item.resetRequested.connect(() => SilkConfig.resetKey("drawerShowModeChips"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Show default apps list"))
            item.subtitle = Qt.binding(() => Translation.tr("Populate installed apps immediately when search box is empty"))
            item.checked = Qt.binding(() => SilkConfig.drawerShowDefaultApps)
            item.modified = Qt.binding(() => SilkConfig.isModified("drawerShowDefaultApps"))
            item.toggled.connect(() => SilkConfig.setValue("drawerShowDefaultApps", !SilkConfig.drawerShowDefaultApps))
            item.resetRequested.connect(() => SilkConfig.resetKey("drawerShowDefaultApps"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Keyboard hints footer"))
            item.subtitle = Qt.binding(() => Translation.tr("Display navigation and close keybind hints at the bottom"))
            item.checked = Qt.binding(() => SilkConfig.drawerShowFooterHints)
            item.modified = Qt.binding(() => SilkConfig.isModified("drawerShowFooterHints"))
            item.toggled.connect(() => SilkConfig.setValue("drawerShowFooterHints", !SilkConfig.drawerShowFooterHints))
            item.resetRequested.connect(() => SilkConfig.resetKey("drawerShowFooterHints"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: item.title = Qt.binding(() => Translation.tr("SEARCH PREFIXES & ENGINE"))
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.textRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Clipboard prefix"))
            item.placeholder = ";"
            item.value = Qt.binding(() => String(root.searchCfg?.prefix?.clipboard ?? ";"))
            item.modified = Qt.binding(() => String(root.searchCfg?.prefix?.clipboard ?? ";") !== ";")
            item.committed.connect(val => Config.setNestedValue("search.prefix.clipboard", val || ";"))
            item.resetRequested.connect(() => Config.setNestedValue("search.prefix.clipboard", ";"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.textRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Emoji prefix"))
            item.placeholder = ":"
            item.value = Qt.binding(() => String(root.searchCfg?.prefix?.emojis ?? ":"))
            item.modified = Qt.binding(() => String(root.searchCfg?.prefix?.emojis ?? ":") !== ":")
            item.committed.connect(val => Config.setNestedValue("search.prefix.emojis", val || ":"))
            item.resetRequested.connect(() => Config.setNestedValue("search.prefix.emojis", ":"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.textRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Command prefix"))
            item.placeholder = "$"
            item.value = Qt.binding(() => String(root.searchCfg?.prefix?.shellCommand ?? "$"))
            item.modified = Qt.binding(() => String(root.searchCfg?.prefix?.shellCommand ?? "$") !== "$")
            item.committed.connect(val => Config.setNestedValue("search.prefix.shellCommand", val || "$"))
            item.resetRequested.connect(() => Config.setNestedValue("search.prefix.shellCommand", "$"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.textRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Web search prefix"))
            item.placeholder = "?"
            item.value = Qt.binding(() => String(root.searchCfg?.prefix?.webSearch ?? "?"))
            item.modified = Qt.binding(() => String(root.searchCfg?.prefix?.webSearch ?? "?") !== "?")
            item.committed.connect(val => Config.setNestedValue("search.prefix.webSearch", val || "?"))
            item.resetRequested.connect(() => Config.setNestedValue("search.prefix.webSearch", "?"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.textRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Web search base URL"))
            item.placeholder = "https://www.google.com/search?q="
            item.value = Qt.binding(() => String(root.searchCfg?.engineBaseUrl ?? "https://www.google.com/search?q="))
            item.modified = Qt.binding(() => String(root.searchCfg?.engineBaseUrl ?? "https://www.google.com/search?q=") !== "https://www.google.com/search?q=")
            item.committed.connect(val => Config.setNestedValue("search.engineBaseUrl", val || "https://www.google.com/search?q="))
            item.resetRequested.connect(() => Config.setNestedValue("search.engineBaseUrl", "https://www.google.com/search?q="))
        }
    }
}
