pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.nihil.widgets

// NiHiL design: the family's glass and head; the conversation and the prompt stay the widget's own, placed below.
NihilWidgetFace {
    id: root

    FaceHead {
        id: head
        face: root
        anchors.top: parent.top
        glyph: "psychology"
        title: root.widget.widgetTitle
        trailing: root.small ? "" : root.widget.widgetStatusText
    }

    readonly property real bodyTop: root.padding + head.height + root.dp(8)
    Component.onCompleted: root.widget.placeFaceBody(root.bodyTop, root.padding, root.padding)
    onBodyTopChanged: root.widget.placeFaceBody(root.bodyTop, root.padding, root.padding)
    Component.onDestruction: root.widget.placeFaceBody(-1, -1, -1)
}
