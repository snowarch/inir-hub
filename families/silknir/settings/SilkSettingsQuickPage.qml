pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.silknir.core

// 3. Quick Panel page: configures real visible sections inside UtilitiesBody.qml.
ColumnLayout {
    id: root
    spacing: 10

    readonly property var quickKeys: [
        "quickShowPrivacy", "quickShowConnections", "quickShowToggles",
        "quickShowTools", "quickShowAudio", "quickShowBrightness", "quickShowWidgetShortcuts"
    ]

    SilkSettingsControls { id: ctrl }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("QUICK PANEL MODULES"))
            item.canReset = Qt.binding(() => SilkConfig.isSectionModified(root.quickKeys))
            item.resetRequested.connect(() => SilkConfig.resetSection(root.quickKeys))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Privacy indicator"))
            item.subtitle = Qt.binding(() => Translation.tr("Show active mic, camera and screen-share alert banner"))
            item.checked = Qt.binding(() => SilkConfig.quickShowPrivacy)
            item.modified = Qt.binding(() => SilkConfig.isModified("quickShowPrivacy"))
            item.toggled.connect(() => SilkConfig.setValue("quickShowPrivacy", !SilkConfig.quickShowPrivacy))
            item.resetRequested.connect(() => SilkConfig.resetKey("quickShowPrivacy"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Connections & energy"))
            item.subtitle = Qt.binding(() => Translation.tr("Show Wi-Fi, Bluetooth dropdowns and Power Profiles"))
            item.checked = Qt.binding(() => SilkConfig.quickShowConnections)
            item.modified = Qt.binding(() => SilkConfig.isModified("quickShowConnections"))
            item.toggled.connect(() => SilkConfig.setValue("quickShowConnections", !SilkConfig.quickShowConnections))
            item.resetRequested.connect(() => SilkConfig.resetKey("quickShowConnections"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Quick toggles"))
            item.subtitle = Qt.binding(() => Translation.tr("Show GameMode, Silent, Night Light, Keep Awake, Eco and HUD"))
            item.checked = Qt.binding(() => SilkConfig.quickShowToggles)
            item.modified = Qt.binding(() => SilkConfig.isModified("quickShowToggles"))
            item.toggled.connect(() => SilkConfig.setValue("quickShowToggles", !SilkConfig.quickShowToggles))
            item.resetRequested.connect(() => SilkConfig.resetKey("quickShowToggles"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Quick widget shortcuts"))
            item.subtitle = Qt.binding(() => Translation.tr("Show Clock, Weather, Media and Reset row inside Quick Toggles"))
            item.checked = Qt.binding(() => SilkConfig.quickShowWidgetShortcuts)
            item.interactive = Qt.binding(() => SilkConfig.quickShowToggles)
            item.modified = Qt.binding(() => SilkConfig.isModified("quickShowWidgetShortcuts"))
            item.toggled.connect(() => SilkConfig.setValue("quickShowWidgetShortcuts", !SilkConfig.quickShowWidgetShortcuts))
            item.resetRequested.connect(() => SilkConfig.resetKey("quickShowWidgetShortcuts"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Utilities & tools"))
            item.subtitle = Qt.binding(() => Translation.tr("Show Screenshot, OSK, Clipboard, Cheatsheet, Settings and Lock"))
            item.checked = Qt.binding(() => SilkConfig.quickShowTools)
            item.modified = Qt.binding(() => SilkConfig.isModified("quickShowTools"))
            item.toggled.connect(() => SilkConfig.setValue("quickShowTools", !SilkConfig.quickShowTools))
            item.resetRequested.connect(() => SilkConfig.resetKey("quickShowTools"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Audio & microphone"))
            item.subtitle = Qt.binding(() => Translation.tr("Show output/input volume sliders and device pickers"))
            item.checked = Qt.binding(() => SilkConfig.quickShowAudio)
            item.modified = Qt.binding(() => SilkConfig.isModified("quickShowAudio"))
            item.toggled.connect(() => SilkConfig.setValue("quickShowAudio", !SilkConfig.quickShowAudio))
            item.resetRequested.connect(() => SilkConfig.resetKey("quickShowAudio"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Display brightness"))
            item.subtitle = Qt.binding(() => Translation.tr("Show monitor backlight slider when supported"))
            item.checked = Qt.binding(() => SilkConfig.quickShowBrightness)
            item.modified = Qt.binding(() => SilkConfig.isModified("quickShowBrightness"))
            item.toggled.connect(() => SilkConfig.setValue("quickShowBrightness", !SilkConfig.quickShowBrightness))
            item.resetRequested.connect(() => SilkConfig.resetKey("quickShowBrightness"))
        }
    }
}
