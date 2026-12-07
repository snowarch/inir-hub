pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.iris.widgets

// iRiS design: the family's plate and head; the conversation and the prompt stay the widget's own, placed below,
// and wear the design (AiAgentWidget.design).
IrisWidgetFace {
    id: root

    readonly property real bodyTop: root.padding + root.dp(20) + root.gap
    Component.onCompleted: {
        root.widget.placeFaceBody(root.bodyTop, root.padding, root.padding)
        root.widget.wearFace(root, "iris", root.fontMain)
    }
    onBodyTopChanged: root.widget.placeFaceBody(root.bodyTop, root.padding, root.padding)
    onFontMainChanged: root.widget.wearFace(root, "iris", root.fontMain)
    Component.onDestruction: {
        root.widget.placeFaceBody(-1, -1, -1)
        root.widget.leaveFace(root)
    }

    FaceHeader {
        face: root
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: root.dp(20)
        glyph: "psychology"
        text: root.widget.widgetTitle
        trailing: root.small ? "" : root.widget.widgetStatusText
    }
}
