import QtQuick
import Quickshell
import qs
import qs.modules.common
import qs.services
import qs.modules.arawato.style

QtObject {
    id: root

    readonly property var surfaces: [
        {
            id: "arawatoTopBar",
            families: ["arawato"],
            kind: "edge",
            labelKey: "Top chevron bar",
            icon: "toolbar",
            layoutScope: "enabledOutputs",
            slots: ["top", "bottom"],
            editableProperties: [],
            collisionPolicy: "swap-edge",
            resetScopes: ["surface", "family"]
        },
        {
            id: "arawatoBottomBar",
            families: ["arawato"],
            kind: "edge",
            labelKey: "Bottom chevron bar",
            icon: "dock_to_bottom",
            layoutScope: "enabledOutputs",
            slots: ["top", "bottom"],
            editableProperties: [],
            collisionPolicy: "swap-edge",
            resetScopes: ["surface", "family"]
        }
    ]
    readonly property var editKeys: ["arawato.bars"]
    readonly property var rebuilds: ["arawatoTopBar", "arawatoBottomBar"]

    function _edgeFor(surfaceId: string): string {
        return surfaceId === "arawatoTopBar"
            ? (ArawatoStyle.cfg?.bars?.top?.edge ?? "top")
            : (ArawatoStyle.cfg?.bars?.bottom?.edge ?? "bottom")
    }

    function surfaceState(surfaceId: string, desc: var, outputName: string): var {
        if (surfaceId !== "arawatoTopBar" && surfaceId !== "arawatoBottomBar")
            return null
        const isTop = surfaceId === "arawatoTopBar"
        return {
            ok: true,
            id: surfaceId,
            slot: root._edgeFor(surfaceId),
            enabled: isTop
                ? (ArawatoStyle.cfg?.bars?.top?.enabled ?? true)
                : (ArawatoStyle.cfg?.bars?.bottom?.enabled ?? true),
            scope: desc.layoutScope,
            outputName: outputName,
            enabledOutputs: ArawatoStyle.cfg?.bars?.screenList ?? [],
            source: isTop ? "arawato.bars.top.edge" : "arawato.bars.bottom.edge"
        }
    }

    function occupant(surfaceId: string, slot: string, outputName: string): string {
        const other = surfaceId === "arawatoTopBar" ? "arawatoBottomBar"
            : surfaceId === "arawatoBottomBar" ? "arawatoTopBar" : ""
        if (other.length === 0)
            return ""
        const state = ShellLayoutController.currentState(other, outputName)
        return state.ok && state.enabled && state.slot === slot ? other : ""
    }

    function moveSurface(surfaceId: string, slot: string, outputName: string, swapWith: string): bool {
        if (slot !== "top" && slot !== "bottom")
            return false
        const key = surfaceId === "arawatoTopBar" ? "arawato.bars.top.edge"
            : surfaceId === "arawatoBottomBar" ? "arawato.bars.bottom.edge" : ""
        if (key.length === 0)
            return false
        ArawatoStyle.setConfigValue(key.replace(/^arawato\./, ""), slot)
        if (swapWith === "arawatoTopBar" || swapWith === "arawatoBottomBar") {
            const otherKey = swapWith === "arawatoTopBar" ? "bars.top.edge" : "bars.bottom.edge"
            ArawatoStyle.setConfigValue(otherKey, slot === "top" ? "bottom" : "top")
        }
        return true
    }

    function setProperty(surfaceId: string, key: string, value: var, outputName: string): var {
        return { ok: false, code: "unsupported-property", message: "Fixed TUI bar geometry" }
    }

    function resetSurface(surfaceId: string, outputName: string): var {
        if (surfaceId !== "arawatoTopBar" && surfaceId !== "arawatoBottomBar")
            return null
        return ShellLayoutController.moveSurface(surfaceId, surfaceId === "arawatoTopBar" ? "top" : "bottom", outputName)
    }

    function desktopInsets(outputName: string, result: var): var {
        if (!(ArawatoStyle.cfg?.bars?.reserveSpace ?? true))
            return result
        const screens = ArawatoStyle.cfg?.bars?.screenList ?? []
        if (!ShellLayoutController.outputEnabled(screens, outputName))
            return result
        if (!(GlobalStates.barOpen ?? true))
            return result

        const thickness = ArawatoStyle.barHeight + ArawatoStyle.barMargin * 2
        if (ShellLayoutController.panelEnabled("arawatoTopBar")
                && (ArawatoStyle.cfg?.bars?.top?.enabled ?? true)) {
            const edge = root._edgeFor("arawatoTopBar")
            result.barEdge = edge
            result.barThickness = thickness
            ShellLayoutController.applyInset(result, edge, thickness)
        }
        if (ShellLayoutController.panelEnabled("arawatoBottomBar")
                && (ArawatoStyle.cfg?.bars?.bottom?.enabled ?? true)) {
            const edge = root._edgeFor("arawatoBottomBar")
            result.dockEdge = edge
            result.dockThickness = thickness
            ShellLayoutController.applyInset(result, edge, thickness)
        }
        return result
    }
}
