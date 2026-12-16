pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.silknir.core

// 5. Wallpapers & Backdrop page: SilkWallpapers shortcut, Niri-only SilkBackdrop controls,
// adaptive palette sync on wallpaper apply, and shared iNiR wallpaper/theming preferences.
ColumnLayout {
    id: root
    spacing: 10

    readonly property var bgCfg: { void Config.revision; return Config.options?.background ?? ({}) }
    readonly property var themeCfg: { void Config.revision; return Config.options?.appearance?.wallpaperTheming ?? ({}) }
    readonly property var backdropKeys: ["backdropEnabled", "backdropScrimOpacity", "syncAdaptiveOnWallpaper"]
    readonly property bool backdropSupported: CompositorService.niriNative || CompositorService.isUmbriel

    SilkSettingsControls { id: ctrl }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("WALLPAPERS & BACKDROP"))
            item.canReset = Qt.binding(() => SilkConfig.isSectionModified(root.backdropKeys))
            item.resetRequested.connect(() => SilkConfig.resetSection(root.backdropKeys))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.actionRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Wallpapers"))
            item.subtitle = Qt.binding(() => Translation.tr("Browse library and apply to main or backdrop"))
            item.buttonText = Qt.binding(() => Translation.tr("Open"))
            item.iconName = "wallpaper"
            item.triggered.connect(() => SilkState.open("wallpapers"))
        }
    }

    Loader {
        Layout.fillWidth: true
        visible: !root.backdropSupported
        sourceComponent: ctrl.noticeBanner
        onLoaded: {
            item.iconName = "layers_clear"
            item.title = Qt.binding(() => Translation.tr("Overview backdrop requires native Niri"))
            item.subtitle = Qt.binding(() => Translation.tr("SilkBackdrop uses Niri place-within-backdrop and is disabled automatically on Umbriel and Hyprland."))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Overview backdrop"))
            item.subtitle = Qt.binding(() => root.backdropSupported
                ? Translation.tr("Paint wallpaper and silk veil behind Niri overview")
                : Translation.tr("Unavailable on current compositor"))
            item.checked = Qt.binding(() => SilkConfig.backdropEnabled)
            item.effectiveOn = Qt.binding(() => SilkConfig.backdropEnabled && root.backdropSupported)
            item.interactive = Qt.binding(() => root.backdropSupported)
            item.statusTag = Qt.binding(() => root.backdropSupported ? "" : Translation.tr("Niri only"))
            item.modified = Qt.binding(() => SilkConfig.isModified("backdropEnabled"))
            item.toggled.connect(() => SilkConfig.setValue("backdropEnabled", !SilkConfig.backdropEnabled))
            item.resetRequested.connect(() => SilkConfig.resetKey("backdropEnabled"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sliderRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Backdrop scrim opacity"))
            item.subtitle = Qt.binding(() => Translation.tr("Solid dark veil over the overview backdrop (zero blur)"))
            item.minValue = 10
            item.maxValue = 85
            item.stepSize = 5
            item.interactive = Qt.binding(() => root.backdropSupported && SilkConfig.backdropEnabled)
            item.value = Qt.binding(() => SilkConfig.backdropScrimOpacity)
            item.valueText = Qt.binding(() => SilkConfig.backdropScrimOpacity + "%")
            item.modified = Qt.binding(() => SilkConfig.isModified("backdropScrimOpacity"))
            item.moved.connect(v => SilkConfig.setValue("backdropScrimOpacity", Math.round(v)))
            item.resetRequested.connect(() => SilkConfig.resetKey("backdropScrimOpacity"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Sync adaptive palette on wallpaper"))
            item.subtitle = Qt.binding(() => Translation.tr("Switch SiLKNiR preset to Adaptive whenever you apply a wallpaper"))
            item.checked = Qt.binding(() => SilkConfig.syncAdaptiveOnWallpaper)
            item.modified = Qt.binding(() => SilkConfig.isModified("syncAdaptiveOnWallpaper"))
            item.toggled.connect(() => SilkConfig.setValue("syncAdaptiveOnWallpaper", !SilkConfig.syncAdaptiveOnWallpaper))
            item.resetRequested.connect(() => SilkConfig.resetKey("syncAdaptiveOnWallpaper"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: item.title = Qt.binding(() => Translation.tr("WALLPAPER ENGINE"))
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Scaling mode"))
            item.options = Qt.binding(() => [
                { id: "fill", label: Translation.tr("Fill") },
                { id: "fit", label: Translation.tr("Fit") },
                { id: "stretch", label: Translation.tr("Stretch") },
                { id: "tile", label: Translation.tr("Tile") }
            ])
            item.currentValue = Qt.binding(() => String(root.bgCfg?.fillMode ?? "fill"))
            item.modified = Qt.binding(() => String(root.bgCfg?.fillMode ?? "fill") !== "fill")
            item.picked.connect(val => Config.setNestedValue("background.fillMode", val))
            item.resetRequested.connect(() => Config.setNestedValue("background.fillMode", "fill"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Multi-monitor wallpapers"))
            item.subtitle = Qt.binding(() => Translation.tr("Keep an independent wallpaper per monitor"))
            item.checked = Qt.binding(() => Boolean(root.bgCfg?.multiMonitor?.enable ?? false))
            item.modified = Qt.binding(() => Boolean(root.bgCfg?.multiMonitor?.enable ?? false) !== false)
            item.toggled.connect(() => Config.setNestedValue("background.multiMonitor.enable", !Boolean(root.bgCfg?.multiMonitor?.enable ?? false)))
            item.resetRequested.connect(() => Config.setNestedValue("background.multiMonitor.enable", false))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Animated wallpapers"))
            item.subtitle = Qt.binding(() => Translation.tr("Play GIF and video backgrounds"))
            item.checked = Qt.binding(() => Boolean(root.bgCfg?.enableAnimation ?? true))
            item.modified = Qt.binding(() => Boolean(root.bgCfg?.enableAnimation ?? true) !== true)
            item.toggled.connect(() => Config.setNestedValue("background.enableAnimation", !Boolean(root.bgCfg?.enableAnimation ?? true)))
            item.resetRequested.connect(() => Config.setNestedValue("background.enableAnimation", true))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Pause animations on battery"))
            item.subtitle = Qt.binding(() => Translation.tr("Freeze live wallpapers while discharging"))
            item.checked = Qt.binding(() => Boolean(root.bgCfg?.pauseAnimationOnBattery ?? true))
            item.modified = Qt.binding(() => Boolean(root.bgCfg?.pauseAnimationOnBattery ?? true) !== true)
            item.toggled.connect(() => Config.setNestedValue("background.pauseAnimationOnBattery", !Boolean(root.bgCfg?.pauseAnimationOnBattery ?? true)))
            item.resetRequested.connect(() => Config.setNestedValue("background.pauseAnimationOnBattery", true))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Wallpaper transition"))
            item.subtitle = Qt.binding(() => Translation.tr("Animate wallpaper transitions when switching backgrounds"))
            item.checked = Qt.binding(() => Boolean(root.bgCfg?.transition?.enable ?? true))
            item.modified = Qt.binding(() => Boolean(root.bgCfg?.transition?.enable ?? true) !== true)
            item.toggled.connect(() => Config.setNestedValue("background.transition.enable", !Boolean(root.bgCfg?.transition?.enable ?? true)))
            item.resetRequested.connect(() => Config.setNestedValue("background.transition.enable", true))
        }
    }

    Loader {
        Layout.fillWidth: true
        visible: Boolean(root.bgCfg?.transition?.enable ?? true)
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Transition effect"))
            item.options = Qt.binding(() => [
                { id: "crossfade", label: Translation.tr("Crossfade") },
                { id: "wipe", label: Translation.tr("Wipe") },
                { id: "grow", label: Translation.tr("Grow") },
                { id: "wave", label: Translation.tr("Wave") },
                { id: "outer", label: Translation.tr("Outer") },
                { id: "simple", label: Translation.tr("Simple") },
                { id: "none", label: Translation.tr("None") }
            ])
            item.currentValue = Qt.binding(() => String(root.bgCfg?.transition?.type ?? "crossfade"))
            item.modified = Qt.binding(() => String(root.bgCfg?.transition?.type ?? "crossfade") !== "crossfade")
            item.picked.connect(val => Config.setNestedValue("background.transition.type", val))
            item.resetRequested.connect(() => Config.setNestedValue("background.transition.type", "crossfade"))
        }
    }

    Loader {
        Layout.fillWidth: true
        visible: Boolean(root.bgCfg?.transition?.enable ?? true)
        sourceComponent: ctrl.sliderRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Transition duration"))
            item.minValue = 200
            item.maxValue = 2500
            item.stepSize = 100
            item.value = Qt.binding(() => Math.max(200, Math.min(2500, Number(root.bgCfg?.transition?.duration ?? 800))))
            item.valueText = Qt.binding(() => Math.round(Number(root.bgCfg?.transition?.duration ?? 800)) + " ms")
            item.modified = Qt.binding(() => Number(root.bgCfg?.transition?.duration ?? 800) !== 800)
            item.moved.connect(v => Config.setNestedValue("background.transition.duration", Math.round(v)))
            item.resetRequested.connect(() => Config.setNestedValue("background.transition.duration", 800))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Pause live wallpapers"))
            item.subtitle = Qt.binding(() => Translation.tr("Freeze MP4/GIF playback to save CPU/GPU when windows cover the desktop"))
            item.options = Qt.binding(() => [
                { id: "covered", label: Translation.tr("When covered") },
                { id: "fullscreen", label: Translation.tr("Fullscreen") },
                { id: "never", label: Translation.tr("Never") }
            ])
            item.currentValue = Qt.binding(() => String(root.bgCfg?.videoPause ?? "covered"))
            item.modified = Qt.binding(() => String(root.bgCfg?.videoPause ?? "covered") !== "covered")
            item.picked.connect(val => Config.setNestedValue("background.videoPause", val))
            item.resetRequested.connect(() => Config.setNestedValue("background.videoPause", "covered"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: item.title = Qt.binding(() => Translation.tr("PALETTE SYNC"))
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Sync apps with wallpaper"))
            item.subtitle = Qt.binding(() => Translation.tr("Propagate wallpaper palette to GTK and Qt apps"))
            item.checked = Qt.binding(() => Boolean(root.themeCfg?.enableAppsAndShell ?? true))
            item.modified = Qt.binding(() => Boolean(root.themeCfg?.enableAppsAndShell ?? true) !== true)
            item.toggled.connect(() => Config.setNestedValue("appearance.wallpaperTheming.enableAppsAndShell", !Boolean(root.themeCfg?.enableAppsAndShell ?? true)))
            item.resetRequested.connect(() => Config.setNestedValue("appearance.wallpaperTheming.enableAppsAndShell", true))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Sync terminals"))
            item.subtitle = Qt.binding(() => Translation.tr("Apply generated wallpaper colors to terminal emulators"))
            item.checked = Qt.binding(() => Boolean(root.themeCfg?.enableTerminal ?? true))
            item.modified = Qt.binding(() => Boolean(root.themeCfg?.enableTerminal ?? true) !== true)
            item.toggled.connect(() => Config.setNestedValue("appearance.wallpaperTheming.enableTerminal", !Boolean(root.themeCfg?.enableTerminal ?? true)))
            item.resetRequested.connect(() => Config.setNestedValue("appearance.wallpaperTheming.enableTerminal", true))
        }
    }
}
