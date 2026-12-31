pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.modules.common
import qs.modules.iris.background
import qs.modules.iris.bar
import qs.modules.iris.frame
import qs.modules.iris.style
import qs.modules.shared.background

Item {
    id: root

    IrisVerbs {}
    IrisDevSims {}

    component CriticalPanelLoader: LazyLoader {
        required property string identifier
        property bool extraCondition: true
        active: Config.ready && IrisGate.official
            && (Config.options?.enabledPanels ?? []).includes(identifier)
            && extraCondition
    }

    // The wallpaper is the first thing anyone sees, with desktop widgets on it or without.
    CriticalPanelLoader {
        identifier: "irisBackground"
        extraCondition: Config.options?.iris?.modules?.desktopWidgets ?? true
        component: Background { family: "iris" }
    }

    CriticalPanelLoader {
        identifier: "irisBackground"
        extraCondition: !(Config.options?.iris?.modules?.desktopWidgets ?? true)
        component: IrisBackground {}
    }

    LazyLoader {
        active: Config.ready && IrisGate.official
        component: IrisReservations {}
    }

    CriticalPanelLoader {
        identifier: "irisBar"
        component: IrisBar {}
    }
}
