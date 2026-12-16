pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.shared.background.widgets
import qs.modules.silknir.core

// Independent per-family widget state coordinator for SiLKNiR.
// Seeds and reconciles the full built-in + custom widget catalog inside DesktopWidgetLayout.familyEnables["silknir"]
// with only a lightweight default (`clock`) active and 0 cost for disabled widgets.
// Syncs SilkConfig.widgets master toggle cleanly by saving/restoring SiLKNiR's enabled widget keys.
Scope {
    id: root

    property var _savedEnabledKeys: ["clock"]
    property bool _syncingMaster: false

    function _currentEntry(): var {
        const list = DesktopWidgetLayout.familyEnables ?? []
        return Array.from(list).find(entry => entry && entry.family === "silknir") ?? null
    }

    function _writeSilknirWidgets(widgetsMap: var): void {
        const others = Array.from(DesktopWidgetLayout.familyEnables ?? [])
            .filter(entry => entry && entry.family !== "silknir")
        others.push({ family: "silknir", widgets: widgetsMap })
        Config.setNestedValue(DesktopWidgetLayout.familyEnablesPath, others)
    }

    function _ensureSeeded(): void {
        if (!SilkState.worn || !Config.ready)
            return
        const entries = DesktopWidgetRegistry.entries ?? []
        if (entries.length === 0)
            return

        const existing = root._currentEntry()
        const currentMap = existing?.widgets ?? null
        const nextMap = currentMap ? Object.assign({}, currentMap) : ({})
        let dirty = !existing

        for (let i = 0; i < entries.length; i++) {
            const key = String(entries[i]?.key ?? "")
            if (key.length === 0 || !DesktopWidgetRegistry.offered(key, "silknir"))
                continue
            if (nextMap[key] === undefined) {
                nextMap[key] = !existing && SilkConfig.widgets && (key === "clock")
                dirty = true
            }
        }

        const customList = CustomWidgets.widgets ?? []
        for (let i = 0; i < customList.length; i++) {
            const cid = String(customList[i]?.id ?? "")
            if (cid.length === 0) continue
            const cKey = "custom." + cid
            if (nextMap[cKey] === undefined) {
                nextMap[cKey] = false
                dirty = true
            }
        }

        if (dirty)
            root._writeSilknirWidgets(nextMap)
    }

    function _applyMasterToggle(enabled: bool): void {
        if (!SilkState.worn || !Config.ready || root._syncingMaster)
            return
        root._syncingMaster = true
        const existing = root._currentEntry()
        const currentMap = Object.assign({}, existing?.widgets ?? ({}))
        const keys = Object.keys(currentMap)

        if (!enabled) {
            const activeKeys = keys.filter(k => Boolean(currentMap[k]))
            if (activeKeys.length > 0)
                root._savedEnabledKeys = activeKeys
            let changed = false
            for (let i = 0; i < keys.length; i++) {
                if (currentMap[keys[i]]) {
                    currentMap[keys[i]] = false
                    changed = true
                }
            }
            if (changed)
                root._writeSilknirWidgets(currentMap)
        } else {
            const anyOn = keys.some(k => Boolean(currentMap[k]))
            if (!anyOn) {
                const toRestore = (root._savedEnabledKeys && root._savedEnabledKeys.length > 0)
                    ? root._savedEnabledKeys
                    : ["clock"]
                for (let i = 0; i < toRestore.length; i++)
                    currentMap[toRestore[i]] = true
                root._writeSilknirWidgets(currentMap)
            }
        }
        root._syncingMaster = false
    }

    Component.onCompleted: root._ensureSeeded()

    Connections {
        target: SilkState.worn ? Config : null
        function onReadyChanged(): void { root._ensureSeeded() }
    }

    Connections {
        target: SilkState.worn ? DesktopWidgetRegistry : null
        function onEntriesChanged(): void { root._ensureSeeded() }
    }

    Connections {
        target: SilkState.worn ? CustomWidgets : null
        function onWidgetsChanged(): void { root._ensureSeeded() }
    }

    Connections {
        target: SilkState.worn ? SilkConfig : null
        function onWidgetsChanged(): void { root._applyMasterToggle(SilkConfig.widgets) }
    }

    Connections {
        target: SilkState
        function onWornChanged(): void {
            if (SilkState.worn) {
                root._ensureSeeded()
            } else if (GlobalStates.widgetEditMode) {
                GlobalStates.widgetEditMode = false
                GlobalStates.selectedDesktopWidget = ""
            }
        }
    }

    Connections {
        target: SilkState.worn ? GlobalStates : null
        function onScreenLockedChanged(): void {
            if (GlobalStates.screenLocked && GlobalStates.widgetEditMode) {
                GlobalStates.widgetEditMode = false
                GlobalStates.selectedDesktopWidget = ""
            }
        }
    }
}
