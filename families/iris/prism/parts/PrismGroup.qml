import QtQuick
import qs.services
import qs.modules.iris.components
import qs.modules.iris.settings
import qs.modules.iris.style
import qs.modules.iris.prism.core
import qs.modules.iris.prism.model
import qs.modules.iris.prism.controls

Item {
    id: root
    property var entry: ({ title: "", rows: [] })
    property string flashPath: ""
    property color tint: PrismTheme.accent
    property bool ruled: true
    readonly property string title: String(root.entry?.title ?? "")
    readonly property var titles: Array.from(root.entry?.titles ?? [root.title])
    readonly property string glyph: String(root.entry?.glyph ?? IrisOptions.groupGlyphs[root.title] ?? "tune")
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

    readonly property real markSize: PrismTheme.dp(30)
    readonly property real indent: root.markSize + PrismTheme.dp(14)
    readonly property real lead: root.ruled ? PrismTheme.dp(28) : PrismTheme.dp(8)
    readonly property real titleHeight: head.titleHeight
    readonly property real headY: root.lead + Math.max(0, Math.round((root.markSize - root.titleHeight) / 2))
    implicitHeight: rows.y + (root.bodyRows.length > 0 ? rows.implicitHeight : 0) + PrismTheme.dp(20)

    PrismFade {
        x: -PrismTheme.dp(16)
        y: root.lead - PrismTheme.dp(14)
        width: root.width + PrismTheme.dp(32)
        height: root.height - y - PrismTheme.dp(6)
        radius: PrismTheme.cardRadius
        tone: PrismTheme.washNear(IrisStyle.iconHue(root.tint))
        far: 0
        opacity: root.glow
        visible: root.glow > 0
    }
    Rectangle {
        visible: root.ruled
        width: root.width
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: PrismTheme.line }
            GradientStop { position: 0.4; color: PrismTheme.line }
            GradientStop { position: 1; color: "transparent" }
        }
    }
    IrisSquircle {
        visible: root.headed
        y: root.lead + Math.max(0, Math.round((root.titleHeight - root.markSize) / 2))
        width: root.markSize
        height: width
        tint: root.tint
        glyph: root.glyph
    }
    PrismGroupHead {
        id: head
        visible: root.headed
        x: root.indent
        y: root.headY
        width: root.width - root.indent
        size: PrismTheme.head
        glow: root.glow
        voice: PrismTheme.voiceOf(root.tint)
        entry: root.entry
    }
    PrismSection {
        id: rows
        compact: rows.width < PrismTheme.dp(520)
        x: root.indent
        y: root.headed ? head.y + head.implicitHeight + PrismTheme.dp(10) : root.lead
        width: root.width - root.indent
        title: root.title
        rows: root.bodyRows
        headlessKey: root.headed ? head.headlessKey : ""
        editable: !root.headed || head.on
        flashPath: root.flashPath
    }
}
