pragma ComponentBehavior: Bound

// One line of the lyrics, filling as it is sung, or three dots where nobody sings

import QtQuick
import qs.modules.common
import "root:modules/common/functions/LyricsMath.js" as LyricsMath

Item {
    id: line

    property real d: 1
    property var entry: null
    property real place: 0   // lines away from the sung one; negative: sung already
    property real away: 0    // 0 to 1: how far a gap is folded
    property int pixel: 64
    property int bigSize: 64
    property real lineGap: 26
    property real songTime: 0

    readonly property bool gap: line.entry?.gap ?? false
    readonly property string text: line.entry && !line.gap ? line.entry.text : ""
    readonly property real dot: 20 * line.d
    // Grows as a picture, not as text: no line breaks differently on its way
    readonly property real size: {
        const a = Math.abs(line.place), s = LyricsMath.smooth, side = Math.min(1, 0.56 * line.bigSize / line.pixel)
        return a <= 1 ? 1 + (side - 1) * s(a) : side * (1 - 0.21 * s(Math.min(1, a - 1)))
    }
    readonly property real sung: line.text !== "" ? LyricsMath.sungTo(line.entry.words, line.songTime) : 0
    readonly property rect caret: {
        void (base.text + base.lineCount + base.contentWidth + base.contentHeight + base.font.pixelSize + base.width)
        // The edit can still hold the line before for a moment: never ask past what it holds
        if (line.sung <= 0 || base.text !== line.text) return Qt.rect(0, 0, 0, 0)
        const i = Math.min(Math.floor(line.sung), base.length), f = line.sung - i
        const a = base.positionToRectangle(i)
        if (f <= 0 || i >= base.length) return a
        const b = base.positionToRectangle(i + 1)
        return b.y === a.y ? Qt.rect(a.x + (b.x - a.x) * f, a.y, 0, a.height) : a
    }
    readonly property real presence: line.gap ? 1 - LyricsMath.smooth(line.away) : 1
    readonly property real body: line.gap ? line.dot * 2.2 * line.presence
        : line.entry ? base.contentHeight * line.size : line.bigSize * 0.6
    height: line.body + line.lineGap * line.presence

    component LineText: TextEdit {
        width: line.width
        text: line.text
        readOnly: true
        enabled: false
        selectByMouse: false
        activeFocusOnPress: false
        textFormat: TextEdit.PlainText
        textMargin: 0
        wrapMode: TextEdit.Wrap
        horizontalAlignment: TextEdit.AlignHCenter
        color: FamilyStyle.onMedia
        font.family: FamilyStyle.fontMain
        font.pixelSize: line.pixel
        font.weight: FamilyStyle.weight(Font.Bold)
    }

    Item {
        width: parent.width
        height: base.contentHeight
        transformOrigin: Item.Top
        scale: line.size
        visible: !line.gap
        LineText { id: base; opacity: 0.5 }
        // Sung so far: whole rows, and the row being sung up to here, with a soft edge
        Item {
            anchors.fill: parent
            visible: line.sung > 0
            Item {
                width: parent.width
                height: line.caret.y
                clip: true
                LineText {}
            }
            Item {
                y: line.caret.y
                width: line.caret.x
                height: line.caret.height
                clip: true
                LineText { y: -line.caret.y }
            }
            Item {
                x: line.caret.x
                y: line.caret.y
                width: 22 * line.d
                height: line.caret.height
                clip: true
                opacity: 0.45
                visible: line.caret.x > 0 && line.sung < line.text.length
                LineText { x: -line.caret.x; y: -line.caret.y }
            }
        }
    }

    Row {
        id: dots
        anchors.horizontalCenter: parent.horizontalCenter
        y: (line.body - height) / 2
        visible: line.gap
        spacing: line.dot * 0.8
        readonly property real part: line.gap && line.entry.until > line.entry.time
            ? Math.max(0, Math.min(1, (line.songTime - line.entry.time) / (line.entry.until - line.entry.time))) : 0
        readonly property real leaving: line.gap ? LyricsMath.smooth(1 - (line.entry.until - line.songTime) / 0.5) : 0
        Repeater {
            model: 3
            Rectangle {
                id: light
                required property int index
                readonly property real lit: LyricsMath.smooth(dots.part * 3.3 - light.index)
                width: line.dot
                height: width
                radius: width / 2
                color: FamilyStyle.accent
                opacity: 0.3 + 0.7 * light.lit
                scale: (0.82 + 0.18 * light.lit) * (1 - dots.leaving)
            }
        }
    }
}
