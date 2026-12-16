pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Dialogs
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.silknir.core

// 8. Lock & Session page: opt-in customLock with safe fallback warning, lockscreen backdrop
// (desktop / custom image or video / solid colour, blur, scrim, animation), visible elements,
// official iNiR 3.2.1 SDDM sync (delegated 100% to MaterialThemeLoader) and shared idle timers.
ColumnLayout {
    id: root
    spacing: 10

    readonly property var opts: { void Config.revision; return Config.options ?? ({}) }
    readonly property var backdropKeys: ["lockBackgroundMode", "lockBackgroundPath", "lockBlur", "lockScrim"]
    readonly property var lockKeys: ["customLock", "lockShowClock", "lockShowMedia", "lockShowLyrics", "lockShowPowerActions", "lockShowStatus", "sessionConfirm"]
    readonly property var idleChoices: [
        { id: "0", label: Translation.tr("Never") },
        { id: "60", label: "1m" },
        { id: "180", label: "3m" },
        { id: "300", label: "5m" },
        { id: "600", label: "10m" },
        { id: "900", label: "15m" },
        { id: "1800", label: "30m" }
    ]

    function _fileUrlToPath(u: url): string {
        const s = String(u ?? "")
        if (s.startsWith("file://"))
            return decodeURIComponent(s.slice(7))
        return s
    }

    FileDialog {
        id: lockMediaDialog
        title: Translation.tr("Choose lockscreen image or video")
        currentFolder: Wallpapers.wallpapersHome ? ("file://" + Wallpapers.wallpapersHome) : ""
        nameFilters: [
            Translation.tr("Images & Videos") + " (*.png *.jpg *.jpeg *.webp *.gif *.mp4 *.webm *.mkv)",
            Translation.tr("All files") + " (*)"
        ]
        onAccepted: {
            GlobalStates.settingsNativeDialogOpen = false
            const p = root._fileUrlToPath(lockMediaDialog.selectedFile)
            if (p.length > 0) {
                SilkConfig.setValue("lockBackgroundMode", "custom")
                SilkConfig.setValue("lockBackgroundPath", p)
            }
        }
        onRejected: GlobalStates.settingsNativeDialogOpen = false
    }

    Component.onDestruction: {
        if (GlobalStates.settingsNativeDialogOpen)
            GlobalStates.settingsNativeDialogOpen = false
    }

    SilkSettingsControls { id: ctrl }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.noticeBanner
        onLoaded: {
            item.iconName = "verified_user"
            item.title = Qt.binding(() => Translation.tr("Safe shared LockSurface fallback"))
            item.subtitle = Qt.binding(() => Translation.tr("SiLKNiR never replaces Lock.qml. When disabled or if any load error occurs, iNiR automatically falls back to the shared LockSurface."))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("LOCKSCREEN BACKDROP"))
            item.canReset = Qt.binding(() => SilkConfig.isSectionModified(root.backdropKeys))
            item.resetRequested.connect(() => SilkConfig.resetSection(root.backdropKeys))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Background source"))
            item.subtitle = Qt.binding(() => Translation.tr("Keep desktop wallpaper, pick a custom image/video, or use solid silk void"))
            item.options = Qt.binding(() => [
                { id: "desktop", label: Translation.tr("Desktop") },
                { id: "custom", label: Translation.tr("Custom") },
                { id: "colour", label: Translation.tr("Solid") }
            ])
            item.currentValue = Qt.binding(() => SilkConfig.lockBackgroundMode)
            item.interactive = Qt.binding(() => SilkConfig.customLock)
            item.modified = Qt.binding(() => SilkConfig.isModified("lockBackgroundMode"))
            item.picked.connect(val => SilkConfig.setValue("lockBackgroundMode", val))
            item.resetRequested.connect(() => SilkConfig.resetKey("lockBackgroundMode"))
        }
    }

    Loader {
        Layout.fillWidth: true
        visible: SilkConfig.lockBackgroundMode === "custom"
        sourceComponent: ctrl.textRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Custom image or video path"))
            item.subtitle = Qt.binding(() => Translation.tr("Supports images, GIFs and MP4/WebM videos (~/... allowed)"))
            item.placeholder = "~/Pictures/lock.png"
            item.value = Qt.binding(() => SilkConfig.lockBackgroundPath)
            item.interactive = Qt.binding(() => SilkConfig.customLock)
            item.modified = Qt.binding(() => SilkConfig.isModified("lockBackgroundPath"))
            item.committed.connect(val => SilkConfig.setValue("lockBackgroundPath", val))
            item.resetRequested.connect(() => SilkConfig.resetKey("lockBackgroundPath"))
        }
    }

    Loader {
        Layout.fillWidth: true
        visible: SilkConfig.lockBackgroundMode === "custom"
        sourceComponent: ctrl.actionRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Browse lockscreen media"))
            item.subtitle = Qt.binding(() => Translation.tr("Pick a local image, GIF or video file"))
            item.actionLabel = Qt.binding(() => Translation.tr("Choose file…"))
            item.interactive = Qt.binding(() => SilkConfig.customLock)
            item.triggered.connect(() => {
                GlobalStates.settingsNativeDialogOpen = true
                lockMediaDialog.open()
            })
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sliderRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Backdrop blur"))
            item.subtitle = Qt.binding(() => (SilkConfig.ecoEffective || SilkConfig.memoryOver)
                ? Translation.tr("Paused automatically while Eco, Low Power or memory pressure is active")
                : Translation.tr("Single-pass blur active only while the screen is locked (0% = off)"))
            item.minValue = 0
            item.maxValue = 100
            item.stepSize = 5
            item.value = Qt.binding(() => SilkConfig.lockBlur)
            item.valueText = Qt.binding(() => SilkConfig.lockBlur + "%")
            item.interactive = Qt.binding(() => SilkConfig.customLock && SilkConfig.lockBackgroundMode !== "colour")
            item.modified = Qt.binding(() => SilkConfig.isModified("lockBlur"))
            item.moved.connect(v => SilkConfig.setValue("lockBlur", Math.round(v)))
            item.resetRequested.connect(() => SilkConfig.resetKey("lockBlur"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sliderRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Backdrop dimming (scrim)"))
            item.subtitle = Qt.binding(() => Translation.tr("Dark-glass veil opacity behind the lock card for legibility"))
            item.minValue = 0
            item.maxValue = 100
            item.stepSize = 5
            item.value = Qt.binding(() => SilkConfig.lockScrim)
            item.valueText = Qt.binding(() => SilkConfig.lockScrim + "%")
            item.interactive = Qt.binding(() => SilkConfig.customLock)
            item.modified = Qt.binding(() => SilkConfig.isModified("lockScrim"))
            item.moved.connect(v => SilkConfig.setValue("lockScrim", Math.round(v)))
            item.resetRequested.connect(() => SilkConfig.resetKey("lockScrim"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Animate video/GIF on lock screen"))
            item.subtitle = Qt.binding(() => Translation.tr("Play animated wallpapers while locked (off = static frame to save battery)"))
            item.checked = Qt.binding(() => Boolean(root.opts?.lock?.enableAnimation ?? false))
            item.modified = Qt.binding(() => Boolean(root.opts?.lock?.enableAnimation ?? false) !== false)
            item.toggled.connect(() => Config.setNestedValue("lock.enableAnimation", !Boolean(root.opts?.lock?.enableAnimation ?? false)))
            item.resetRequested.connect(() => Config.setNestedValue("lock.enableAnimation", false))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("LOCK SCREEN & ELEMENTS"))
            item.canReset = Qt.binding(() => SilkConfig.isSectionModified(root.lockKeys))
            item.resetRequested.connect(() => SilkConfig.resetSection(root.lockKeys))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("SiLKNiR lock screen"))
            item.subtitle = Qt.binding(() => Translation.tr("Use custom Silksong lock surface (off = shared fallback)"))
            item.checked = Qt.binding(() => SilkConfig.customLock)
            item.modified = Qt.binding(() => SilkConfig.isModified("customLock"))
            item.toggled.connect(() => SilkConfig.setCustomLock(!SilkConfig.customLock))
            item.resetRequested.connect(() => SilkConfig.resetKey("customLock"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Lockscreen clock"))
            item.subtitle = Qt.binding(() => Translation.tr("Show large serif time and date on SiLKNiR lock screen"))
            item.checked = Qt.binding(() => SilkConfig.lockShowClock)
            item.interactive = Qt.binding(() => SilkConfig.customLock)
            item.modified = Qt.binding(() => SilkConfig.isModified("lockShowClock"))
            item.toggled.connect(() => SilkConfig.setValue("lockShowClock", !SilkConfig.lockShowClock))
            item.resetRequested.connect(() => SilkConfig.resetKey("lockShowClock"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Lockscreen media controls"))
            item.subtitle = Qt.binding(() => Translation.tr("Show bottom MPRIS playback pill while media is active"))
            item.checked = Qt.binding(() => SilkConfig.lockShowMedia)
            item.interactive = Qt.binding(() => SilkConfig.customLock)
            item.modified = Qt.binding(() => SilkConfig.isModified("lockShowMedia"))
            item.toggled.connect(() => SilkConfig.setValue("lockShowMedia", !SilkConfig.lockShowMedia))
            item.resetRequested.connect(() => SilkConfig.resetKey("lockShowMedia"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Lockscreen synced lyrics"))
            item.subtitle = Qt.binding(() => Translation.tr("Show live synced lyrics via LyricsService while media plays (off by default)"))
            item.checked = Qt.binding(() => SilkConfig.lockShowLyrics)
            item.interactive = Qt.binding(() => SilkConfig.customLock && SilkConfig.lockShowMedia)
            item.modified = Qt.binding(() => SilkConfig.isModified("lockShowLyrics"))
            item.toggled.connect(() => SilkConfig.setValue("lockShowLyrics", !SilkConfig.lockShowLyrics))
            item.resetRequested.connect(() => SilkConfig.resetKey("lockShowLyrics"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Lockscreen power actions"))
            item.subtitle = Qt.binding(() => Translation.tr("Show Suspend, Reboot and Power off buttons on lock card"))
            item.checked = Qt.binding(() => SilkConfig.lockShowPowerActions)
            item.interactive = Qt.binding(() => SilkConfig.customLock)
            item.modified = Qt.binding(() => SilkConfig.isModified("lockShowPowerActions"))
            item.toggled.connect(() => SilkConfig.setValue("lockShowPowerActions", !SilkConfig.lockShowPowerActions))
            item.resetRequested.connect(() => SilkConfig.resetKey("lockShowPowerActions"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Battery & status indicator"))
            item.subtitle = Qt.binding(() => Translation.tr("Show compact battery charge pill in the top-right corner"))
            item.checked = Qt.binding(() => SilkConfig.lockShowStatus)
            item.interactive = Qt.binding(() => SilkConfig.customLock)
            item.modified = Qt.binding(() => SilkConfig.isModified("lockShowStatus"))
            item.toggled.connect(() => SilkConfig.setValue("lockShowStatus", !SilkConfig.lockShowStatus))
            item.resetRequested.connect(() => SilkConfig.resetKey("lockShowStatus"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Two-step session confirmation"))
            item.subtitle = Qt.binding(() => Translation.tr("Require confirmation in SilkSession before Log out, Reboot, Firmware or Power off"))
            item.checked = Qt.binding(() => SilkConfig.sessionConfirm)
            item.modified = Qt.binding(() => SilkConfig.isModified("sessionConfirm"))
            item.toggled.connect(() => SilkConfig.setValue("sessionConfirm", !SilkConfig.sessionConfirm))
            item.resetRequested.connect(() => SilkConfig.resetKey("sessionConfirm"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: item.title = Qt.binding(() => Translation.tr("LOGIN SCREEN (SDDM)"))
    }

    Loader {
        Layout.fillWidth: true
        visible: !MaterialThemeLoader.loginScreenInstalled
        sourceComponent: ctrl.noticeBanner
        onLoaded: {
            item.iconName = "info"
            item.title = Qt.binding(() => Translation.tr("iNiR SDDM login theme not detected"))
            item.subtitle = Qt.binding(() => Translation.tr("Install the official iNiR SDDM theme via iNiR setup to enable automatic SDDM sync. SiLKNiR never modifies system theme files directly."))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Login screen look"))
            item.subtitle = Qt.binding(() => Translation.tr("Synced automatically to SDDM by iNiR's MaterialThemeLoader"))
            item.options = Qt.binding(() => [
                { id: "auto", label: Translation.tr("Auto") },
                { id: "iris", label: "iRiS" },
                { id: "waffle", label: "Waffle" },
                { id: "classic", label: Translation.tr("Classic") }
            ])
            item.currentValue = Qt.binding(() => String(root.opts?.lock?.loginScreen ?? "auto"))
            item.interactive = Qt.binding(() => MaterialThemeLoader.loginScreenInstalled)
            item.modified = Qt.binding(() => String(root.opts?.lock?.loginScreen ?? "auto") !== "auto")
            item.picked.connect(val => Config.setNestedValue("lock.loginScreen", val))
            item.resetRequested.connect(() => Config.setNestedValue("lock.loginScreen", "auto"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Login screen style"))
            item.subtitle = Qt.binding(() => Translation.tr("Backdrop framing style for the synced SDDM login screen"))
            item.options = Qt.binding(() => [
                { id: "cover", label: Translation.tr("Cover") },
                { id: "frame", label: Translation.tr("Frame") },
                { id: "lens", label: Translation.tr("Lens") }
            ])
            item.currentValue = Qt.binding(() => String(root.opts?.lock?.loginStyle ?? "cover"))
            item.interactive = Qt.binding(() => MaterialThemeLoader.loginScreenInstalled)
            item.modified = Qt.binding(() => String(root.opts?.lock?.loginStyle ?? "cover") !== "cover")
            item.picked.connect(val => Config.setNestedValue("lock.loginStyle", val))
            item.resetRequested.connect(() => Config.setNestedValue("lock.loginStyle", "cover"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: item.title = Qt.binding(() => Translation.tr("IDLE & SECURITY (SHARED)"))
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Lock before sleep"))
            item.subtitle = Qt.binding(() => Translation.tr("Lock session automatically before suspend"))
            item.checked = Qt.binding(() => Boolean(root.opts?.idle?.lockBeforeSleep ?? true))
            item.modified = Qt.binding(() => Boolean(root.opts?.idle?.lockBeforeSleep ?? true) !== true)
            item.toggled.connect(() => Config.setNestedValue("idle.lockBeforeSleep", !Boolean(root.opts?.idle?.lockBeforeSleep ?? true)))
            item.resetRequested.connect(() => Config.setNestedValue("idle.lockBeforeSleep", true))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Require password to power off"))
            item.subtitle = Qt.binding(() => Translation.tr("Ask for PAM authentication before reboot or power off from lock screen"))
            item.checked = Qt.binding(() => Boolean(root.opts?.lock?.security?.requirePasswordToPower ?? true))
            item.modified = Qt.binding(() => Boolean(root.opts?.lock?.security?.requirePasswordToPower ?? true) !== true)
            item.toggled.connect(() => Config.setNestedValue("lock.security.requirePasswordToPower", !Boolean(root.opts?.lock?.security?.requirePasswordToPower ?? true)))
            item.resetRequested.connect(() => Config.setNestedValue("lock.security.requirePasswordToPower", true))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Turn screen off after"))
            item.options = Qt.binding(() => root.idleChoices)
            item.currentValue = Qt.binding(() => String(Number(root.opts?.idle?.screenOffTimeout ?? 300)))
            item.modified = Qt.binding(() => Number(root.opts?.idle?.screenOffTimeout ?? 300) !== 300)
            item.picked.connect(val => Config.setNestedValue("idle.screenOffTimeout", Number(val)))
            item.resetRequested.connect(() => Config.setNestedValue("idle.screenOffTimeout", 300))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Lock screen after"))
            item.options = Qt.binding(() => root.idleChoices)
            item.currentValue = Qt.binding(() => String(Number(root.opts?.idle?.lockTimeout ?? 600)))
            item.modified = Qt.binding(() => Number(root.opts?.idle?.lockTimeout ?? 600) !== 600)
            item.picked.connect(val => Config.setNestedValue("idle.lockTimeout", Number(val)))
            item.resetRequested.connect(() => Config.setNestedValue("idle.lockTimeout", 600))
        }
    }
}
