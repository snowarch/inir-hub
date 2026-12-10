import QtQuick
import Quickshell.Io
import qs.modules.common
import qs.modules.arawato.style
import qs.modules.arawato.state

Item {
    id: root

    IpcHandler {
        target: "arawato"

        function toggle(surface: string): string {
            const target = String(surface ?? "").toLowerCase()
            if (target === "core" || target === "launcher" || target === "system" || target === "overview") {
                if ((ArawatoStyle.cfg?.core?.mode ?? "onDemand") === "off")
                    return "disabled"
                GlobalStates.overviewOpen = !GlobalStates.overviewOpen
                return GlobalStates.overviewOpen ? "opened" : "closed"
            }
            if (target === "quickpanel" || target === "menu") {
                ArawatoState.togglePopup("top", "mainMenu", "")
                return "toggled"
            }
            return "unknown"
        }

        function close(): void {
            ArawatoState.closePopups()
            GlobalStates.overviewOpen = false
        }

        function expand(segmentId: string): void {
            ArawatoState.setSegmentCollapsed(String(segmentId ?? ""), false)
        }

        function collapse(segmentId: string): void {
            ArawatoState.setSegmentCollapsed(String(segmentId ?? ""), true)
        }
    }
}
