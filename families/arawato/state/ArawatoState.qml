pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.services
import qs.modules.common
import qs.modules.arawato.style

Singleton {
    id: root

    readonly property bool worn: Plugins.active === "arawato"
    readonly property bool active: worn && !ArawatoStyle.lowPower
    readonly property var cfg: ArawatoStyle.cfg

    property string topPopupId: ""
    property string bottomPopupId: ""
    property var selectedTrayItem: null
    property string popupOutputName: ""

    readonly property var windows: {
        if (CompositorService.isNiri) {
            const list = NiriService.sortWindowsByLayout(NiriService.windows ?? [])
            return list.map(w => ({
                id: w?.id ?? -1,
                appId: String(w?.app_id ?? ""),
                title: String(w?.title ?? w?.app_id ?? "window"),
                focused: Boolean(w?.is_focused),
                workspaceId: w?.workspace_id ?? null,
                raw: w,
                wayland: null
            }))
        }
        if (CompositorService.isHyprland) {
            const list = Array.from(Hyprland.toplevels?.values ?? [])
            return list.map(t => {
                const li = t?.lastIpcObject ?? ({})
                const appId = String(li["class"] ?? li["initialClass"] ?? t?.wayland?.appId ?? "")
                const wsId = li["workspace"]?.id ?? t?.workspace?.id ?? null
                return {
                    id: String(t?.address ?? ""),
                    appId: appId,
                    title: String(t?.title ?? appId ?? "window"),
                    focused: Boolean(t?.activated),
                    workspaceId: wsId,
                    raw: t,
                    wayland: t?.wayland ?? null
                }
            })
        }
        const tls = Array.from(ToplevelManager.toplevels?.values ?? [])
        return tls.map((t, idx) => ({
            id: idx,
            appId: String(t?.appId ?? ""),
            title: String(t?.title ?? t?.appId ?? "window"),
            focused: Boolean(t?.activated),
            workspaceId: 1,
            raw: t,
            wayland: t
        }))
    }

    function workspacesFor(outputName: string): var {
        if (CompositorService.isNiri) {
            const all = Array.isArray(NiriService.allWorkspaces) ? NiriService.allWorkspaces : []
            const filtered = outputName.length > 0 ? all.filter(ws => (ws?.output ?? "") === outputName) : all
            const list = (filtered.length > 0 ? filtered : all).slice().sort((a, b) => (a?.idx ?? 0) - (b?.idx ?? 0))
            return list.map(ws => ({
                id: ws?.id,
                idx: Number(ws?.idx ?? 1),
                name: String(ws?.name ?? ws?.idx ?? 1),
                output: String(ws?.output ?? ""),
                focused: Boolean(ws?.is_focused || ws?.is_active),
                raw: ws
            }))
        }
        if (CompositorService.isHyprland) {
            const all = Array.from(Hyprland.workspaces?.values ?? []).filter(ws => (ws?.id ?? 0) > 0)
            const filtered = outputName.length > 0 ? all.filter(ws => (ws?.monitor?.name ?? ws?.monitor ?? "") === outputName) : all
            const list = (filtered.length > 0 ? filtered : all).slice().sort((a, b) => (a?.id ?? 0) - (b?.id ?? 0))
            const focusedId = Hyprland.focusedWorkspace?.id ?? -1
            return list.map(ws => ({
                id: ws?.id,
                idx: Number(ws?.id ?? 1),
                name: String(ws?.name ?? ws?.id ?? 1),
                output: String(ws?.monitor?.name ?? ws?.monitor ?? ""),
                focused: Number(ws?.id ?? -2) === focusedId || Boolean(ws?.focused),
                raw: ws
            }))
        }
        return [{ id: 1, idx: 1, name: "1", output: outputName, focused: true, raw: null }]
    }

    function focusWindow(win: var): void {
        if (!win) return
        if (CompositorService.isNiri && win.id !== undefined && win.id !== -1) {
            NiriService.focusWindow(win.id)
            return
        }
        if (CompositorService.isHyprland && String(win.id ?? "").length > 0) {
            Hyprland.dispatch("focuswindow address:" + win.id)
            return
        }
        if (win.wayland && win.wayland.activate) win.wayland.activate()
        else if (win.raw && win.raw.activate) win.raw.activate()
    }

    function closeWindow(win: var): void {
        if (!win) return
        if (CompositorService.isNiri && win.id !== undefined && win.id !== -1) {
            NiriService.closeWindow(win.id)
            return
        }
        if (CompositorService.isHyprland && String(win.id ?? "").length > 0) {
            Hyprland.dispatch("closewindow address:" + win.id)
            return
        }
        if (win.wayland && win.wayland.close) win.wayland.close()
        else if (win.raw && win.raw.close) win.raw.close()
    }

    function switchWorkspace(ws: var): void {
        if (!ws) return
        if (CompositorService.isNiri) {
            if (ws.idx !== undefined && ws.idx !== null) NiriService.switchToWorkspace(Number(ws.idx))
            else if (ws.id !== undefined && ws.id !== null) NiriService.switchToWorkspaceById(ws.id)
            return
        }
        if (CompositorService.isHyprland && ws.idx !== undefined) {
            Hyprland.dispatch("workspace " + ws.idx)
        }
    }

    function stepWorkspace(delta: int): void {
        if (CompositorService.isNiri) {
            if (delta > 0) NiriService.focusWorkspaceDown()
            else if (delta < 0) NiriService.focusWorkspaceUp()
            return
        }
        if (CompositorService.isHyprland) {
            Hyprland.dispatch(delta > 0 ? "workspace e+1" : "workspace e-1")
        }
    }

    function togglePopup(barId: string, segmentId: string, outputName: string): void {
        if (barId === "top") {
            topPopupId = (topPopupId === segmentId && popupOutputName === outputName) ? "" : segmentId
            if (topPopupId.length > 0) bottomPopupId = ""
        } else {
            bottomPopupId = (bottomPopupId === segmentId && popupOutputName === outputName) ? "" : segmentId
            if (bottomPopupId.length > 0) topPopupId = ""
        }
        popupOutputName = outputName
    }

    function closePopups(): void {
        topPopupId = ""
        bottomPopupId = ""
    }

    function isSegmentCollapsed(segmentId: string): bool {
        return Array.from(ArawatoStyle.cfg?.bars?.collapsedSegments ?? []).includes(segmentId)
    }

    function setSegmentCollapsed(segmentId: string, collapsed: bool): void {
        const current = Array.from(ArawatoStyle.cfg?.bars?.collapsedSegments ?? [])
        const idx = current.indexOf(segmentId)
        if (collapsed && idx === -1) current.push(segmentId)
        else if (!collapsed && idx !== -1) current.splice(idx, 1)
        else return
        ArawatoStyle.setConfigValue("bars.collapsedSegments", current)
    }

    function toggleSegmentCollapsed(segmentId: string): void {
        setSegmentCollapsed(segmentId, !isSegmentCollapsed(segmentId))
    }

    onWornChanged: { if (!worn) closePopups() }
}
