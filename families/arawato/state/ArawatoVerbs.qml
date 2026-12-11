import QtQuick
import Quickshell.Io
import qs.modules.common
import qs.modules.arawato.style
import qs.modules.arawato.state

Item {
    id: root

    /// Toggle or dismiss aRaWaTo surfaces (core, quickpanel, launcher, system, overview).
    ///
    /// ```kdl
    /// Mod+Space { spawn "inir" "ipc" "arawato" "toggle" "core"; }
    /// ```
    IpcHandler {
        target: "arawato"

        /// Toggle an aRaWaTo surface by name (core, quickpanel, launcher, system, overview)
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

        /// Close active aRaWaTo popups and dismiss the overview
        function close(): void {
            ArawatoState.closePopups()
            GlobalStates.overviewOpen = false
        }

        /// Expand a collapsed bar segment by its registry id
        function expand(segmentId: string): void {
            ArawatoState.setSegmentCollapsed(String(segmentId ?? ""), false)
        }

        /// Collapse an expanded bar segment by its registry id
        function collapse(segmentId: string): void {
            ArawatoState.setSegmentCollapsed(String(segmentId ?? ""), true)
        }
    }
}
