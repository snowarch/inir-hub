pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.silknir.core

// 9. Notifications & OSD page: SilkToasts toggle, duration, rail-safe position, DND,
// quiet hours, GameMode suppression, and SilkOsd toggle & display duration.
ColumnLayout {
    id: root
    spacing: 10

    readonly property var opts: { void Config.revision; return Config.options ?? ({}) }
    readonly property var toastKeys: ["toastsEnabled", "toastDurationMs", "toastPosition"]
    readonly property var osdKeys: ["osdEnabled", "osdDurationMs"]

    SilkSettingsControls { id: ctrl }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("NOTIFICATION TOASTS"))
            item.canReset = Qt.binding(() => SilkConfig.isSectionModified(root.toastKeys))
            item.resetRequested.connect(() => SilkConfig.resetSection(root.toastKeys))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Notification toasts"))
            item.subtitle = Qt.binding(() => Translation.tr("Display passive Silksong popup banners with action buttons"))
            item.checked = Qt.binding(() => SilkConfig.toastsEnabled)
            item.modified = Qt.binding(() => SilkConfig.isModified("toastsEnabled"))
            item.toggled.connect(() => SilkConfig.setValue("toastsEnabled", !SilkConfig.toastsEnabled))
            item.resetRequested.connect(() => SilkConfig.resetKey("toastsEnabled"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Toast position"))
            item.subtitle = Qt.binding(() => Translation.tr("Anchored automatically clear of SilkRail, SilkTab and active bars"))
            item.options = Qt.binding(() => [
                { id: "bottomRight", label: Translation.tr("Bottom Right") },
                { id: "topRight", label: Translation.tr("Top Right") },
                { id: "bottomLeft", label: Translation.tr("Bottom Left") },
                { id: "topLeft", label: Translation.tr("Top Left") }
            ])
            item.currentValue = Qt.binding(() => SilkConfig.toastPosition)
            item.modified = Qt.binding(() => SilkConfig.isModified("toastPosition"))
            item.picked.connect(val => SilkConfig.setValue("toastPosition", val))
            item.resetRequested.connect(() => SilkConfig.resetKey("toastPosition"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sliderRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Toast thread duration"))
            item.subtitle = Qt.binding(() => Translation.tr("Countdown silk thread animation length per toast banner"))
            item.minValue = 3000
            item.maxValue = 15000
            item.stepSize = 1000
            item.interactive = Qt.binding(() => SilkConfig.toastsEnabled)
            item.value = Qt.binding(() => SilkConfig.toastDurationMs)
            item.valueText = Qt.binding(() => (SilkConfig.toastDurationMs / 1000).toFixed(0) + "s")
            item.modified = Qt.binding(() => SilkConfig.isModified("toastDurationMs"))
            item.moved.connect(v => SilkConfig.setValue("toastDurationMs", Math.round(v / 1000) * 1000))
            item.resetRequested.connect(() => SilkConfig.resetKey("toastDurationMs"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Do Not Disturb"))
            item.subtitle = Qt.binding(() => Translation.tr("Suppress notification popup toasts"))
            item.checked = Qt.binding(() => Boolean(Notifications.silent))
            item.modified = Qt.binding(() => Boolean(Notifications.silent) !== false)
            item.toggled.connect(() => Notifications.toggleSilent())
            item.resetRequested.connect(() => { if (Notifications.silent) Notifications.toggleSilent() })
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Scheduled quiet hours"))
            item.subtitle = Qt.binding(() => Translation.tr("Mute popup banners automatically during configured quiet hours"))
            item.checked = Qt.binding(() => Boolean(root.opts?.notifications?.quietHours?.enable ?? false))
            item.modified = Qt.binding(() => Boolean(root.opts?.notifications?.quietHours?.enable ?? false) !== false)
            item.toggled.connect(() => Config.setNestedValue("notifications.quietHours.enable", !Boolean(root.opts?.notifications?.quietHours?.enable ?? false)))
            item.resetRequested.connect(() => Config.setNestedValue("notifications.quietHours.enable", false))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Hold notifications in GameMode"))
            item.subtitle = Qt.binding(() => Translation.tr("Suppress notification popups while a fullscreen game is active"))
            item.checked = Qt.binding(() => Boolean(root.opts?.gameMode?.suppressNotifications ?? true))
            item.modified = Qt.binding(() => Boolean(root.opts?.gameMode?.suppressNotifications ?? true) !== true)
            item.toggled.connect(() => Config.setNestedValue("gameMode.suppressNotifications", !Boolean(root.opts?.gameMode?.suppressNotifications ?? true)))
            item.resetRequested.connect(() => Config.setNestedValue("gameMode.suppressNotifications", true))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("SILK-SPOOL OSD"))
            item.canReset = Qt.binding(() => SilkConfig.isSectionModified(root.osdKeys))
            item.resetRequested.connect(() => SilkConfig.resetSection(root.osdKeys))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Silk-Spool OSD"))
            item.subtitle = Qt.binding(() => Translation.tr("Show spool gauge on volume, mute, brightness and mic changes"))
            item.checked = Qt.binding(() => SilkConfig.osdEnabled)
            item.modified = Qt.binding(() => SilkConfig.isModified("osdEnabled"))
            item.toggled.connect(() => SilkConfig.setValue("osdEnabled", !SilkConfig.osdEnabled))
            item.resetRequested.connect(() => SilkConfig.resetKey("osdEnabled"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sliderRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("OSD visible duration"))
            item.subtitle = Qt.binding(() => Translation.tr("Time before the Silk-Spool OSD automatically hides"))
            item.minValue = 800
            item.maxValue = 4000
            item.stepSize = 200
            item.interactive = Qt.binding(() => SilkConfig.osdEnabled)
            item.value = Qt.binding(() => SilkConfig.osdDurationMs)
            item.valueText = Qt.binding(() => (SilkConfig.osdDurationMs / 1000).toFixed(1) + "s")
            item.modified = Qt.binding(() => SilkConfig.isModified("osdDurationMs"))
            item.moved.connect(v => SilkConfig.setValue("osdDurationMs", Math.round(v / 200) * 200))
            item.resetRequested.connect(() => SilkConfig.resetKey("osdDurationMs"))
        }
    }
}
