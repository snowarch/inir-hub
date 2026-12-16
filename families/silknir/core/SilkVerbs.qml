pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.modules.common

// Registers SiLKNiR's shared familyVerbs and exposes the `silknir` IPC target for keyboard-first control.
Scope {
    id: root

    readonly property var verbs: ({
        owner: "silknir",
        family: {
            leave: () => SilkState.closeAll()
        },
        dev: {
            close: () => SilkState.closeAll()
        },
        overview: {
            toggle: () => { SilkState.toggle("drawer") },
            open: () => { SilkState.open("drawer") },
            close: () => { SilkState.close("drawer") },
            clipboardToggle: () => {
                if (SilkState.drawerOpen) {
                    SilkState.close("drawer")
                } else {
                    GlobalStates.overviewSearchPrefix = String(Config.options?.search?.prefix?.clipboard ?? ";")
                    SilkState.open("drawer")
                }
            }
        },
        taskview: {
            toggle: () => { SilkState.toggle("rail") },
            open: () => { SilkState.open("rail") },
            close: () => { SilkState.close("rail") }
        },
        orbit: {
            toggle: () => { SilkState.toggle("rail") },
            open: () => { SilkState.open("rail") },
            close: () => { SilkState.close("rail") }
        },
        sidebar: {
            opens: () => false
        }
    })

    function _syncVerbs(): void {
        if (SilkState.worn) {
            GlobalStates.familyVerbs = root.verbs
        } else if (GlobalStates.familyVerbs === root.verbs) {
            GlobalStates.familyVerbs = ({})
        }
    }

    Component.onCompleted: root._syncVerbs()
    Component.onDestruction: {
        if (GlobalStates.familyVerbs === root.verbs)
            GlobalStates.familyVerbs = ({})
    }

    Connections {
        target: SilkState
        function onWornChanged(): void { root._syncVerbs() }
    }

    /// Keyboard-first control for SiLKNiR capsules, overlays, workspace rail and border frame modes.
    ///
    /// ```kdl
    /// Mod+Space { spawn "inir" "silknir" "toggle" "drawer"; }
    /// Mod+Shift+F { spawn "inir" "silknir" "frame" "ambient"; }
    /// ```
    IpcHandler {
        target: "silknir"

        /// Toggle a SiLKNiR surface (dock, utilities, notifications, weather, clock, music, resources, drawer, settings, rail, wallpapers, widgets)
        function toggle(surface: string): string {
            return SilkState.toggle(String(surface ?? ""))
        }

        /// Open a specific SiLKNiR surface (dock, utilities, notifications, weather, clock, music, resources, drawer, settings, rail, wallpapers, widgets)
        function open(surface: string): string {
            return SilkState.open(String(surface ?? ""))
        }

        /// Close all active SiLKNiR overlays and capsules and release keyboard focus
        function close(): void {
            if (!SilkState.worn) return
            SilkState.closeAll()
        }

        /// Set the border frame mode (hidden, ambient, interactive)
        function frame(mode: string): string {
            return SilkState.setFrameMode(String(mode ?? ""))
        }

        /// Set bar overlap behavior when windows are open (free, dodge, reserve)
        function overlap(mode: string): string {
            return SilkState.setBarOverlapMode(String(mode ?? ""))
        }

        /// Set visual palette preset (silksong, citadel, abyss, moss, adaptive)
        function theme(preset: string): string {
            return SilkState.setThemePreset(String(preset ?? ""))
        }

        /// Set opt-in surface effect mode (solid, silkGlow, crystal, blurred, liquid)
        function effect(mode: string): string {
            const ok = SilkConfig.setSurfaceEffect(String(mode ?? ""))
            return ok ? ("effect:" + SilkConfig.surfaceEffect) : "invalid"
        }

        /// Set bar silhouette style (capsules, ribbon, filigree, hairline)
        function barStyle(style: string): string {
            const ok = SilkConfig.setBarStyle(String(style ?? ""))
            return ok ? ("barStyle:" + SilkConfig.barStyle) : "invalid"
        }

        /// Control SilkDock: toggle/open/close act on the on-demand dock (dockBehavior "toggle");
        /// on/off enable or disable the module. In dodge/always behavior, toggle flips dockEnabled.
        function dock(action: string): string {
            const key = String(action ?? "").trim().toLowerCase()
            if (key === "on" || key === "enable" || key === "true") {
                SilkConfig.setDockEnabled(true)
            } else if (key === "off" || key === "disable" || key === "false") {
                SilkConfig.setDockEnabled(false)
                SilkState.closeDock(false)
            } else if (key === "toggle" || key.length === 0) {
                return SilkState.activateDock()
            } else if (key === "open" || key === "show") {
                if (!SilkConfig.dockToggleMode) { SilkConfig.setDockEnabled(true); return "dock:on" }
                return SilkState.openDock()
            } else if (key === "close" || key === "hide") {
                if (!SilkConfig.dockToggleMode) { SilkConfig.setDockEnabled(false); return "dock:off" }
                return SilkState.closeDock(false)
            } else return "invalid"
            return SilkConfig.dockEnabled ? "dock:on" : "dock:off"
        }

        /// Return current SiLKNiR state and persisted preferences as JSON
        function status(): string {
            return JSON.stringify({
                worn: SilkState.worn,
                activeSurface: SilkState.activeSurface,
                frameMode: SilkConfig.frameMode,
                barOverlapMode: SilkConfig.barOverlapMode,
                barStyle: SilkConfig.barStyle,
                themePreset: SilkConfig.themePreset,
                surfaceEffect: SilkConfig.surfaceEffect,
                effectiveSurfaceEffect: SilkConfig.effectiveSurfaceEffect,
                effectIntensity: SilkConfig.effectIntensity,
                panelAlpha: SilkConfig.panelAlpha,
                halo: SilkConfig.halo,
                eco: SilkConfig.eco,
                ecoEffective: SilkConfig.ecoEffective,
                dockEnabled: SilkConfig.dockEnabled,
                dockOpen: SilkState.dockOpen,
                dockBehavior: SilkConfig.dockBehavior,
                dockPosition: SilkConfig.dockPosition,
                dockOverlapMode: SilkConfig.dockOverlapMode,
                topSegments: SilkConfig.topSegments,
                bottomSegments: SilkConfig.bottomSegments,
                widgets: SilkConfig.widgets,
                customLock: SilkConfig.customLock
            })
        }
    }
}
