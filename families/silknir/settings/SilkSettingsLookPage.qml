pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.silknir.core

// 1. Look & Style page (palettes, custom accent, scheme, opt-in surface effects, opacity, density, ornaments, power).
// Advanced surface effects (Blurred/Liquid) are strictly opt-in and auto-disable under Low Power or memory pressure.
ColumnLayout {
    id: root
    spacing: 10

    property string accentError: ""
    readonly property var opts: { void Config.revision; return Config.options ?? ({}) }
    readonly property var paletteKeys: ["themePreset", "customAccent", "colorScheme"]
    readonly property var effectKeys: ["surfaceEffect", "effectIntensity"]
    readonly property var surfaceKeys: ["panelAlpha", "surfaceDensity", "ornamentIntensity", "halo", "eco"]
    readonly property var motionKeys: ["panelMotion", "eco"]

    SilkSettingsControls { id: ctrl }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("PALETTE & SCHEME"))
            item.canReset = Qt.binding(() => SilkConfig.isSectionModified(root.paletteKeys))
            item.resetRequested.connect(() => {
                root.accentError = ""
                SilkConfig.resetSection(root.paletteKeys)
            })
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Menu style"))
            item.subtitle = Qt.binding(() => Translation.tr("Select palette preset or Adaptive wallpaper hue"))
            item.options = Qt.binding(() => [
                { id: "silksong", label: Translation.tr("Silksong") },
                { id: "citadel", label: Translation.tr("Citadel") },
                { id: "abyss", label: Translation.tr("Abyss") },
                { id: "moss", label: Translation.tr("Moss") },
                { id: "adaptive", label: Translation.tr("Adaptive") }
            ])
            item.currentValue = Qt.binding(() => SilkConfig.themePreset)
            item.modified = Qt.binding(() => SilkConfig.isModified("themePreset"))
            item.picked.connect(val => SilkState.setThemePreset(val))
            item.resetRequested.connect(() => SilkConfig.resetKey("themePreset"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.textRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Custom accent"))
            item.subtitle = Qt.binding(() => Translation.tr("Optional #RRGGBB hex override (empty uses preset)"))
            item.placeholder = "#RRGGBB"
            item.colorPreview = true
            item.value = Qt.binding(() => SilkConfig.customAccent)
            item.validationError = Qt.binding(() => root.accentError)
            item.modified = Qt.binding(() => SilkConfig.isModified("customAccent"))
            item.committed.connect(val => {
                if (!SilkConfig.isValidHex(val)) {
                    root.accentError = Translation.tr("Use #RRGGBB format (leave empty for preset)")
                    return
                }
                root.accentError = ""
                SilkConfig.setValue("customAccent", val)
            })
            item.resetRequested.connect(() => {
                root.accentError = ""
                SilkConfig.resetKey("customAccent")
            })
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Color scheme"))
            item.subtitle = Qt.binding(() => Translation.tr("Switch between dark-glass, parchment light, or shell Auto"))
            item.options = Qt.binding(() => [
                { id: "dark", label: Translation.tr("Dark") },
                { id: "light", label: Translation.tr("Light") },
                { id: "auto", label: Translation.tr("Auto") }
            ])
            item.currentValue = Qt.binding(() => SilkConfig.colorScheme)
            item.modified = Qt.binding(() => SilkConfig.isModified("colorScheme"))
            item.picked.connect(val => SilkConfig.setValue("colorScheme", val))
            item.resetRequested.connect(() => SilkConfig.resetKey("colorScheme"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Color profile scheme"))
            item.subtitle = Qt.binding(() => Translation.tr("iNiR 3.2.1 Material palette generation variant"))
            item.options = Qt.binding(() => [
                { id: "auto", label: Translation.tr("Auto") },
                { id: "scheme-tonal-spot", label: Translation.tr("Tonal Spot") },
                { id: "scheme-expressive", label: Translation.tr("Expressive") },
                { id: "scheme-fidelity", label: Translation.tr("Fidelity") },
                { id: "scheme-content", label: Translation.tr("Content") },
                { id: "scheme-neutral", label: Translation.tr("Neutral") },
                { id: "scheme-monochrome", label: Translation.tr("Monochrome") }
            ])
            item.currentValue = Qt.binding(() => String(root.opts?.appearance?.palette?.type ?? "auto"))
            item.modified = Qt.binding(() => String(root.opts?.appearance?.palette?.type ?? "auto") !== "auto")
            item.picked.connect(val => Config.setNestedValue("appearance.palette.type", val))
            item.resetRequested.connect(() => Config.setNestedValue("appearance.palette.type", "auto"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Accent harmony"))
            item.subtitle = Qt.binding(() => Translation.tr("Group secondary and tertiary tones beside the primary accent"))
            item.options = Qt.binding(() => [
                { id: "accent", label: Translation.tr("Beside accent") },
                { id: "scheme", label: Translation.tr("Full scheme") }
            ])
            item.currentValue = Qt.binding(() => String(root.opts?.appearance?.palette?.harmony ?? "accent"))
            item.modified = Qt.binding(() => String(root.opts?.appearance?.palette?.harmony ?? "accent") !== "accent")
            item.picked.connect(val => Config.setNestedValue("appearance.palette.harmony", val))
            item.resetRequested.connect(() => Config.setNestedValue("appearance.palette.harmony", "accent"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Swap primary and tertiary accents"))
            item.subtitle = Qt.binding(() => Translation.tr("Let the wallpaper's secondary hue lead the shell palette"))
            item.checked = Qt.binding(() => Boolean(root.opts?.appearance?.palette?.swapAccents ?? false))
            item.modified = Qt.binding(() => Boolean(root.opts?.appearance?.palette?.swapAccents ?? false) !== false)
            item.toggled.connect(() => Config.setNestedValue("appearance.palette.swapAccents", !Boolean(root.opts?.appearance?.palette?.swapAccents ?? false)))
            item.resetRequested.connect(() => Config.setNestedValue("appearance.palette.swapAccents", false))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Auto dark/light from wallpaper"))
            item.subtitle = Qt.binding(() => Translation.tr("Automatically match shell polarity to wallpaper brightness"))
            item.checked = Qt.binding(() => Boolean(root.opts?.appearance?.wallpaperTheming?.autoDarkLightMode ?? false))
            item.modified = Qt.binding(() => Boolean(root.opts?.appearance?.wallpaperTheming?.autoDarkLightMode ?? false) !== false)
            item.toggled.connect(() => Config.setNestedValue("appearance.wallpaperTheming.autoDarkLightMode", !Boolean(root.opts?.appearance?.wallpaperTheming?.autoDarkLightMode ?? false)))
            item.resetRequested.connect(() => Config.setNestedValue("appearance.wallpaperTheming.autoDarkLightMode", false))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("SURFACE & VISUAL EFFECTS"))
            item.canReset = Qt.binding(() => SilkConfig.isSectionModified(root.effectKeys))
            item.resetRequested.connect(() => SilkConfig.resetSection(root.effectKeys))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Surface effect"))
            item.subtitle = Qt.binding(() => SilkConfig.surfaceEffectSuppressed
                ? Translation.tr("Suppressed automatically by Low Power, Eco or memory pressure (using Solid)")
                : Translation.tr("Solid (0 GPU), Silk Glow (1-2 px), Crystal (sheen/blur), or opt-in Blurred/Liquid"))
            item.options = Qt.binding(() => [
                { id: "solid", label: Translation.tr("Solid") },
                { id: "silkGlow", label: Translation.tr("Silk Glow") },
                { id: "crystal", label: Translation.tr("Crystal") },
                { id: "blurred", label: Translation.tr("Blurred") },
                { id: "liquid", label: Translation.tr("Liquid") }
            ])
            item.currentValue = Qt.binding(() => SilkConfig.surfaceEffect)
            item.modified = Qt.binding(() => SilkConfig.isModified("surfaceEffect"))
            item.picked.connect(val => SilkConfig.setSurfaceEffect(val))
            item.resetRequested.connect(() => SilkConfig.resetKey("surfaceEffect"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sliderRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Effect intensity"))
            item.subtitle = Qt.binding(() => Translation.tr("Controls glow strength, crystal translucency and opt-in blur/liquid depth"))
            item.minValue = 0
            item.maxValue = 100
            item.stepSize = 5
            item.value = Qt.binding(() => SilkConfig.effectIntensity)
            item.valueText = Qt.binding(() => SilkConfig.effectIntensity + "%")
            item.modified = Qt.binding(() => SilkConfig.isModified("effectIntensity"))
            item.moved.connect(v => SilkConfig.setValue("effectIntensity", Math.round(v)))
            item.resetRequested.connect(() => SilkConfig.resetKey("effectIntensity"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.noticeBanner
        onLoaded: {
            item.iconName = Qt.binding(() => SilkConfig.surfaceEffectSuppressed ? "warning" : "eco")
            item.title = Qt.binding(() => SilkConfig.surfaceEffectSuppressed
                ? Translation.tr("Advanced surface effects paused")
                : Translation.tr("Power & memory safety"))
            item.subtitle = Qt.binding(() => SilkConfig.surfaceEffectSuppressed
                ? Translation.tr("Low Power, Silk Eco or high memory pressure is active; surfaces safely fell back to Solid.")
                : Translation.tr("Blurred and Liquid are opt-in and automatically turn off under Low Power, Silk Eco or memory pressure."))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("SURFACES & ORNAMENTS"))
            item.canReset = Qt.binding(() => SilkConfig.isSectionModified(root.surfaceKeys))
            item.resetRequested.connect(() => SilkConfig.resetSection(root.surfaceKeys))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sliderRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Panel opacity"))
            item.subtitle = Qt.binding(() => Translation.tr("Solid surface opacity without real-time blur"))
            item.minValue = 45
            item.maxValue = 96
            item.stepSize = 2
            item.value = Qt.binding(() => SilkConfig.panelAlpha)
            item.valueText = Qt.binding(() => SilkConfig.panelAlpha + "%")
            item.modified = Qt.binding(() => SilkConfig.isModified("panelAlpha"))
            item.moved.connect(v => SilkConfig.setPanelAlpha(Math.round(v)))
            item.resetRequested.connect(() => SilkConfig.resetKey("panelAlpha"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Surface density"))
            item.subtitle = Qt.binding(() => Translation.tr("Adjust spacing token scale across SiLKNiR surfaces"))
            item.options = Qt.binding(() => [
                { id: "compact", label: Translation.tr("Compact") },
                { id: "balanced", label: Translation.tr("Balanced") },
                { id: "spacious", label: Translation.tr("Spacious") }
            ])
            item.currentValue = Qt.binding(() => SilkConfig.surfaceDensity)
            item.modified = Qt.binding(() => SilkConfig.isModified("surfaceDensity"))
            item.picked.connect(val => SilkConfig.setValue("surfaceDensity", val))
            item.resetRequested.connect(() => SilkConfig.resetKey("surfaceDensity"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Ornament intensity"))
            item.subtitle = Qt.binding(() => Translation.tr("Visual opacity of corner filigree and silk crest vectors"))
            item.options = Qt.binding(() => [
                { id: "full", label: Translation.tr("Full") },
                { id: "subtle", label: Translation.tr("Subtle") },
                { id: "minimal", label: Translation.tr("Minimal") }
            ])
            item.currentValue = Qt.binding(() => SilkConfig.ornamentIntensity)
            item.modified = Qt.binding(() => SilkConfig.isModified("ornamentIntensity"))
            item.picked.connect(val => SilkConfig.setValue("ornamentIntensity", val))
            item.resetRequested.connect(() => SilkConfig.resetKey("ornamentIntensity"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Silk halo"))
            item.subtitle = Qt.binding(() => (SilkConfig.halo && !SilkConfig.haloEffective)
                ? Translation.tr("Suppressed while Eco is active")
                : Translation.tr("2 px reactive outline around surfaces"))
            item.checked = Qt.binding(() => SilkConfig.halo)
            item.effectiveOn = Qt.binding(() => SilkConfig.haloEffective)
            item.statusTag = Qt.binding(() => (SilkConfig.halo && !SilkConfig.haloEffective) ? Translation.tr("Eco") : "")
            item.modified = Qt.binding(() => SilkConfig.isModified("halo"))
            item.toggled.connect(() => SilkConfig.setHalo(!SilkConfig.halo))
            item.resetRequested.connect(() => SilkConfig.resetKey("halo"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("MOTION & LOW POWER"))
            item.canReset = Qt.binding(() => SilkConfig.isSectionModified(root.motionKeys))
            item.resetRequested.connect(() => SilkConfig.resetSection(root.motionKeys))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Panel motion"))
            item.subtitle = Qt.binding(() => !SilkConfig.motionEffective
                ? Translation.tr("Paused while Eco, Low Power or Reduce animations is active")
                : Translation.tr("Liquid elastic open/close, subtle Silk glide, or None for instant panels"))
            item.options = Qt.binding(() => [
                { id: "liquid", label: Translation.tr("Liquid") },
                { id: "silk", label: Translation.tr("Silk") },
                { id: "none", label: Translation.tr("None") }
            ])
            item.currentValue = Qt.binding(() => SilkConfig.panelMotion)
            item.modified = Qt.binding(() => SilkConfig.isModified("panelMotion"))
            item.picked.connect(val => SilkConfig.setPanelMotion(val))
            item.resetRequested.connect(() => SilkConfig.resetKey("panelMotion"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Silk Eco"))
            item.subtitle = Qt.binding(() => SilkConfig.lowPowerActive
                ? Translation.tr("Forced by system low power")
                : Translation.tr("Disables halo and decorative motion"))
            item.checked = Qt.binding(() => SilkConfig.eco)
            item.effectiveOn = Qt.binding(() => SilkConfig.ecoEffective)
            item.statusTag = Qt.binding(() => SilkConfig.lowPowerActive ? Translation.tr("Low power") : "")
            item.tagWarn = Qt.binding(() => SilkConfig.lowPowerActive)
            item.modified = Qt.binding(() => SilkConfig.isModified("eco"))
            item.toggled.connect(() => SilkConfig.setEco(!SilkConfig.eco))
            item.resetRequested.connect(() => SilkConfig.resetKey("eco"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Reduce animations"))
            item.subtitle = Qt.binding(() => Translation.tr("Disable non-essential motion across the shell"))
            item.checked = Qt.binding(() => Boolean(root.opts?.performance?.reduceAnimations ?? false))
            item.modified = Qt.binding(() => Boolean(root.opts?.performance?.reduceAnimations ?? false) !== false)
            item.toggled.connect(() => Config.setNestedValue(
                "performance.reduceAnimations",
                !Boolean(root.opts?.performance?.reduceAnimations ?? false)
            ))
            item.resetRequested.connect(() => Config.setNestedValue("performance.reduceAnimations", false))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Shell Low Power mode"))
            item.subtitle = Qt.binding(() => Translation.tr("Reduces effects and motion shell-wide"))
            item.checked = Qt.binding(() => Boolean(root.opts?.performance?.lowPower ?? false))
            item.modified = Qt.binding(() => Boolean(root.opts?.performance?.lowPower ?? false) !== false)
            item.toggled.connect(() => Config.setNestedValue(
                "performance.lowPower",
                !Boolean(root.opts?.performance?.lowPower ?? false)
            ))
            item.resetRequested.connect(() => Config.setNestedValue("performance.lowPower", false))
        }
    }
}
