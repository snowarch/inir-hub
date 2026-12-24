import QtQuick
import qs.modules.iris.prism.core

// A group of the page: its name over its card.
Item {
    id: root
    property var entry: ({ title: "", rows: [] })
    property string flashPath: ""
    property bool first: false
    // A group that is only its switch, after another: one more line of the same list.
    readonly property bool alone: root.headed && head.alone
    property bool follows: false
    readonly property string title: String(root.entry?.title ?? "")
    readonly property var titles: Array.from(root.entry?.titles ?? [root.title])
    readonly property bool headed: root.title.length > 0
    readonly property var bodyRows: root.headed ? head.bodyRows : Array.from(root.entry?.rows ?? [])

    property real glow: 0
    function flash(): void { glowing.restart() }
    SequentialAnimation {
        id: glowing
        NumberAnimation { target: root; property: "glow"; to: 1; duration: PrismTheme.ms(260); easing.type: Easing.OutCubic }
        PauseAnimation { duration: 900 }
        NumberAnimation { target: root; property: "glow"; to: 0; duration: PrismTheme.ms(900); easing.type: Easing.InOutQuad }
    }

    readonly property real lead: PrismTheme.dp(root.first ? 4 : root.follows && root.alone ? 8 : 26)
    implicitHeight: rows.y + (root.bodyRows.length > 0 ? rows.implicitHeight : -PrismTheme.dp(8))

    FolioGroupHead {
        id: head
        visible: root.headed
        y: root.lead
        width: root.width
        glow: root.glow
        entry: root.entry
    }
    FolioSection {
        id: rows
        compact: rows.width < PrismTheme.dp(520)
        y: root.headed ? head.y + head.implicitHeight + PrismTheme.dp(8) : root.lead
        width: root.width
        title: root.title
        rows: root.bodyRows
        headlessKey: root.headed ? head.headlessKey : ""
        editable: !root.headed || head.on
        flashPath: root.flashPath
    }
}
