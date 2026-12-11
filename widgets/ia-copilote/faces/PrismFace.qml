pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.iris.widgets
import qs.modules.iris.widgets.prism

// Prism design: the slab, its head and the light; the conversation and the prompt stay the widget's own, in the pane,
// and wear the design (AiAgentWidget.design).
PrismFolder {
    id: root

    tabGlyph: "psychology"
    tabText: root.widget.widgetTitle
    flapText: root.small ? "" : root.widget.widgetStatusText
    lightPass: root.widget.widgetBusy ? 1 : 0.4

    Component.onCompleted: {
        root.widget.placeFaceBody(root.paneTop, root.inset, root.inset)
        root.widget.wearFace(root, "prism", root.fontMain)
    }
    onPaneTopChanged: root.widget.placeFaceBody(root.paneTop, root.inset, root.inset)
    onFontMainChanged: root.widget.wearFace(root, "prism", root.fontMain)
    Component.onDestruction: {
        root.widget.placeFaceBody(-1, -1, -1)
        root.widget.leaveFace(root)
    }
}
