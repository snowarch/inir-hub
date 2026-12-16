pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.arawato.style
import Quickshell
import qs.modules.common
import qs.modules.arawato.state
import qs.modules.arawato.bar
import qs.modules.arawato.background

Item {
    id: root

    ArawatoVerbs {}

    component CriticalPanelLoader: LazyLoader {
        required property string identifier
        property bool extraCondition: true
        active: Config.ready
            && (Config.options?.enabledPanels ?? []).includes(identifier)
            && extraCondition
    }

    CriticalPanelLoader {
        identifier: "arawatoBackground"
        component: ArawatoBackground {}
    }

    CriticalPanelLoader {
        identifier: "arawatoTopBar"
        extraCondition: ArawatoStyle.cfg?.bars?.top?.enabled ?? true
        component: ArawatoBar { barId: "top" }
    }

    CriticalPanelLoader {
        identifier: "arawatoBottomBar"
        extraCondition: ArawatoStyle.cfg?.bars?.bottom?.enabled ?? true
        component: ArawatoBar { barId: "bottom" }
    }
}
