pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common
import "../../state"

// Character-cell gauge/slider honoring ansi.look.gauge (blocks, line, dots, bricks, shades, ascii)
// and ansi.look.heat (calm/warm/hot) using strictly public tokens.
Item {
    id: root

    property real value: 0
    property bool hot: false
    property bool interactive: false
    property color fillColor: root.hot && root.useHeat ? root.heatColor : ConnectStyle.accent
    property color trackColor: ConnectStyle.border
    signal seeked(real ratio)
    signal dragging(real ratio)

    readonly property real clamped: Math.max(0, Math.min(1, isNaN(root.value) ? 0 : root.value))
    readonly property string gaugeKind: String(Config.options?.ansi?.look?.gauge ?? "blocks")
    readonly property bool useHeat: Boolean(Config.options?.ansi?.look?.heat ?? true)
    readonly property color heatColor: root.clamped <= 0.2 ? ConnectStyle.danger
        : root.clamped <= 0.45 ? ConnectStyle.secondaryAccent
        : ConnectStyle.success

    readonly property int cellW: Math.max(6, Math.round(ConnectStyle.typeCaption * 0.62))
    readonly property int totalCells: Math.max(4, Math.floor(width / root.cellW))
    readonly property bool bracketed: root.gaugeKind === "ascii"
    readonly property int barCells: Math.max(2, root.totalCells - (root.bracketed ? 2 : 0))
    readonly property int filledCells: Math.round(root.clamped * root.barCells)

    readonly property string onGlyph: {
        if (root.gaugeKind === "line") return "━"
        if (root.gaugeKind === "dots") return "●"
        if (root.gaugeKind === "bricks") return "▰"
        if (root.gaugeKind === "shades") return "▓"
        if (root.gaugeKind === "ascii") return "#"
        return "█"
    }

    readonly property string offGlyph: {
        if (root.gaugeKind === "line") return "─"
        if (root.gaugeKind === "dots") return "·"
        if (root.gaugeKind === "bricks") return "▱"
        if (root.gaugeKind === "shades") return "░"
        if (root.gaugeKind === "ascii") return "."
        return "░"
    }

    implicitHeight: Math.max(16, Math.round(ConnectStyle.typeCaption * 1.4))
    height: implicitHeight

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        Text {
            visible: root.bracketed
            text: "["
            textFormat: Text.PlainText
            color: ConnectStyle.muted
            font.family: ConnectStyle.fontMono
            font.pixelSize: ConnectStyle.typeCaption
            renderType: Text.NativeRendering
        }

        Text {
            text: root.onGlyph.repeat(root.filledCells)
            textFormat: Text.PlainText
            color: root.fillColor
            font.family: ConnectStyle.fontMono
            font.pixelSize: ConnectStyle.typeCaption
            renderType: Text.NativeRendering
        }

        Text {
            text: root.offGlyph.repeat(Math.max(0, root.barCells - root.filledCells))
            textFormat: Text.PlainText
            color: root.trackColor
            font.family: ConnectStyle.fontMono
            font.pixelSize: ConnectStyle.typeCaption
            renderType: Text.NativeRendering
        }

        Text {
            visible: root.bracketed
            text: "]"
            textFormat: Text.PlainText
            color: ConnectStyle.muted
            font.family: ConnectStyle.fontMono
            font.pixelSize: ConnectStyle.typeCaption
            renderType: Text.NativeRendering
        }
    }

    MouseArea {
        id: dragArea
        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: true
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor

        function ratioAt(mx: real): real {
            return Math.max(0, Math.min(1, mx / Math.max(1, width)))
        }

        onPressed: mouse => root.dragging(ratioAt(mouse.x))
        onPositionChanged: mouse => {
            if (pressed) root.dragging(ratioAt(mouse.x))
        }
        onReleased: mouse => root.seeked(ratioAt(mouse.x))
    }
}
