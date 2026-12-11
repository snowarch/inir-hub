import QtQuick
import qs
import qs.modules.common
import qs.modules.arawato.style

// What arawato hands the base as its part `style`: the room its bars take.
// The `style` object (tokens for shared surfaces) comes later; until then shared surfaces wear Material.
QtObject {
    readonly property real thickness: ArawatoStyle.barHeight + ArawatoStyle.barMargin * 2

    function insets(screen: var): var {
        const room = ({ left: 0, top: 0, right: 0, bottom: 0 })
        const o = ArawatoStyle.cfg
        const screens = Array.from(o?.bars?.screenList ?? [])
        const listed = screens.length === 0 || screens.includes(screen?.name ?? "")
        if (!(o?.bars?.reserveSpace ?? true) || !listed || !(GlobalStates.barOpen ?? true))
            return room
        const panels = Config.options?.enabledPanels ?? []
        if (panels.includes("arawatoTopBar") && (o?.bars?.top?.enabled ?? true))
            room[o?.bars?.top?.edge ?? "top"] += thickness
        if (panels.includes("arawatoBottomBar") && (o?.bars?.bottom?.enabled ?? true))
            room[o?.bars?.bottom?.edge ?? "bottom"] += thickness
        return room
    }

    function frameInset(edge: string): real { return insets(null)[edge] ?? 0 }
}
