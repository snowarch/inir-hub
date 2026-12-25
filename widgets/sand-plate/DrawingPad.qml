pragma ComponentBehavior: Bound

// The pad in the widget's settings: the left button draws, the right one erases, and the sand takes that shape until it
// is cleared.
import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.shared.background.widgets
import "sand.mjs" as Sand

WidgetQuickSection {
    id: root

    property string drawing: ""
    property real aspect: 1
    // Shares of the pad's height, as every length here.
    property real penWidth: 0.03
    readonly property real eraser: Math.max(0.035, root.penWidth * 0.6)
    signal drew(text: string)
    signal penPicked(width: real)
    property var saved: []
    signal savedPicked(list: var)

    property var lines: []
    readonly property bool empty: root.lines.length === 0
    function load(): void { root.lines = Sand.fitted(Sand.strokes(root.drawing), root.aspect); ink.requestPaint() }
    onDrawingChanged: root.load()
    onAspectChanged: root.load()
    Component.onCompleted: root.load()

    title: Translation.tr("Drawing")

    Rectangle {
        id: pad
        Layout.fillWidth: true
        Layout.preferredHeight: Math.round(width / root.aspect)
        radius: Appearance.rounding.normal
        color: FamilyStyle.fillQuiet
        border.width: 1
        border.color: FamilyStyle.fillActive

        StyledText {
            anchors.centerIn: parent
            visible: root.empty
            text: Translation.tr("Draw here, hold right click to erase")
            color: FamilyStyle.textSecondary
            font.pixelSize: Appearance.font.pixelSize.small
        }
        Canvas {
            id: ink
            anchors.fill: parent
            readonly property color tone: FamilyStyle.accent
            onToneChanged: requestPaint()
            onPaint: {
                const c = getContext("2d"), h = height
                c.reset()
                c.strokeStyle = ink.tone; c.lineCap = "round"; c.lineJoin = "round"
                for (const line of root.lines) {
                    c.lineWidth = Math.max(1.5, line.w * h)
                    c.beginPath(); c.moveTo(line.p[0][0] * h, line.p[0][1] * h); c.lineTo(line.p[0][0] * h + 0.1, line.p[0][1] * h)
                    for (const p of line.p) c.lineTo(p[0] * h, p[1] * h)
                    c.stroke()
                }
            }
        }
        MouseArea {
            id: pen
            property var last: null
            property bool erasing: false
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            preventStealing: true
            cursorShape: pen.erasing ? Qt.BlankCursor : Qt.CrossCursor
            function spot(x: real, y: real): var { return [Math.max(0, Math.min(root.aspect, x / height)), Math.max(0, Math.min(1, y / height))] }
            function erase(to: var): void { root.lines = Sand.erased(root.lines, pen.last ?? to, to, root.eraser); pen.last = to; ink.requestPaint() }
            function down(x: real, y: real, button: int): void {
                if (pen.last) return // the other button is already at work
                const p = pen.spot(x, y)
                pen.erasing = button === Qt.RightButton
                if (pen.erasing) { pen.erase(p); return }
                root.lines = root.lines.concat([{ w: root.penWidth, p: [p] }]); pen.last = p; ink.requestPaint()
            }
            function moved(x: real, y: real): void {
                const p = pen.spot(x, y)
                if (!pen.last || Math.hypot(p[0] - pen.last[0], p[1] - pen.last[1]) < 0.01) return
                if (pen.erasing) { pen.erase(p); return }
                root.lines[root.lines.length - 1].p.push(p); pen.last = p; ink.requestPaint()
            }
            function up(button: int): void {
                if (!pen.last || (button === Qt.RightButton) !== pen.erasing) return
                pen.last = null; pen.erasing = false
                const text = Sand.write(root.aspect, root.lines)
                if (text !== root.drawing) root.drew(text)
            }
            onPressed: mouse => pen.down(mouse.x, mouse.y, mouse.button)
            onPositionChanged: mouse => pen.moved(mouse.x, mouse.y)
            onReleased: mouse => pen.up(mouse.button)
            onCanceled: { pen.last = null; pen.erasing = false; root.load() }
        }
        Rectangle {
            visible: pen.erasing
            width: root.eraser * 2 * pad.height; height: width; radius: width / 2
            x: pen.mouseX - width / 2; y: pen.mouseY - height / 2
            color: FamilyStyle.fillActive
            border.width: 1.5
            border.color: FamilyStyle.text
            MaterialSymbol { x: parent.width * 0.75; y: -height * 0.6; text: "ink_eraser"; fill: 1; iconSize: Appearance.font.pixelSize.huge; color: FamilyStyle.text }
        }
    }
    WidgetEditAction {
        Layout.fillWidth: true
        plate: true
        enabled: !root.empty
        iconName: "ink_eraser"
        label: Translation.tr("Clear drawing")
        onClicked: root.drew("")
    }
    WidgetQuickSlider {
        title: Translation.tr("Line width")
        from: 1
        to: 15
        value: Math.round(root.penWidth * 100)
        onCommitted: width => root.penPicked(width / 100)
    }
    SavedDrawings {
        Layout.topMargin: 8
        drawing: root.drawing
        saved: root.saved
        onPicked: text => root.drew(text)
        onChanged: list => root.savedPicked(list)
    }
}
