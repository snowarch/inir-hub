pragma ComponentBehavior: Bound

// One line of the lyrics, from the left (a right-to-left script from the right), sung word by word (LyricWord), or three dots where nobody sings. It finds its own place:
// when the sung line changes it springs there, a moment after the line above it, so the lines move as a wave.

import QtQuick
import QtQuick.Effects
import qs.modules.common
import "root:modules/common/functions/LyricsMath.js" as LyricsMath
import "Backing.js" as Backing

Item {
    id: line

    property real d: 1
    property bool classic: false // its rows centred
    property var entry: null
    property int distance: 0     // lines after the sung one; negative: sung already
    property bool near: false    // close enough to the sung line to be drawn
    property int pixel: 58
    property real targetY: 0
    property real delay: 0       // seconds it waits before it moves
    property real songTime: 0
    property bool hovered: false // the pointer is on it: a click plays from it
    property bool browsing: false // the lyrics are being scrolled through: every line in focus

    readonly property bool gap: line.entry?.gap ?? false
    readonly property bool sung: line.distance === 0
    readonly property string text: line.entry && !line.gap ? line.entry.text : ""
    readonly property real dot: 17 * line.d
    readonly property bool rtl: /[\u0590-\u08ff]/.test(line.text)

    // Still being sung after the column moved on to the next line (a held last word): it stays lit, sharp and
    // swelling until its last word is done, then settles like the others
    readonly property bool singing: !line.gap && line.entry !== null && line.songTime >= line.entry.time
        && line.songTime < (line.entry.until ?? 0) + 0.3
    // 1 while it is the line being sung: it lights and dims, never switches
    property real lit: line.sung || line.singing ? 1 : 0
    Behavior on lit { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
    // Out of focus by how far it is from the sung line
    property real blur: line.singing || line.hovered || line.browsing ? 0 : Math.min(0.55, 0.15 * Math.abs(line.distance))
    Behavior on blur { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
    // Three dots take room only while nobody sings
    property real dots: line.gap && line.sung ? 1 : 0
    Behavior on dots { NumberAnimation { duration: 500; easing.type: Easing.InOutCubic } }

    readonly property real extent: line.gap ? line.dot * 2.4 * line.dots
        : line.near ? line.layout.height : line.pixel * 1.25
    height: line.extent

    // ── Its place, on a spring that settles with the slightest overshoot ──
    property real velocity: 0
    property real wait: 0
    property bool placed: false
    function settle(): void {
        line.y = line.targetY
        line.velocity = 0
        spring.running = false
    }
    onTargetYChanged: {
        if (!line.placed || !line.near) { line.placed = true; line.settle(); return }
        spring.running = true
    }
    onDistanceChanged: line.wait = line.delay
    onNearChanged: if (!line.near) line.settle()
    FrameAnimation {
        id: spring
        onTriggered: {
            let dt = Math.min(0.05, spring.frameTime)
            if (line.wait > 0 && !line.browsing) { line.wait -= dt; return }
            // About half a second to arrive; quicker while the lyrics are scrolled, so they keep up with the wheel
            const w = line.browsing ? 17 : 11, z = 0.8
            let y = line.y, v = line.velocity
            while (dt > 0) {
                const h = Math.min(dt, 1 / 240)
                v += (-w * w * (y - line.targetY) - 2 * z * w * v) * h
                y += v * h
                dt -= h
            }
            if (Math.abs(y - line.targetY) < 0.2 && Math.abs(v) < 3) { line.settle(); return }
            line.y = y
            line.velocity = v
        }
    }

    FontMetrics {
        id: metrics
        font.family: FamilyStyle.fontMain
        font.pixelSize: line.pixel
        font.weight: FamilyStyle.weight(Font.Bold)
        font.hintingPreference: Font.PreferNoHinting // as the words are drawn
    }
    // Backing vocals (in brackets) are smaller, in rows of their own under the line
    readonly property int backPixel: Math.round(line.pixel * 0.62)
    FontMetrics {
        id: backMetrics
        font.family: FamilyStyle.fontMain
        font.pixelSize: line.backPixel
        font.weight: FamilyStyle.weight(Font.Bold)
        font.hintingPreference: Font.PreferNoHinting
    }
    readonly property var parts: Backing.parts(line.text)
    // The words in rows, right to left in a right-to-left script: [{text, from, to, x, y, w, row, back, rowH}].
    // The line's words first, then the backing ones under them, without their brackets. A word runs up to the next
    // one of its kind, so its punctuation comes with it; a space after it stays a space.
    readonly property var layout: {
        const all = line.near && line.text !== "" ? (line.entry.words ?? []) : []
        const out = []
        let top = 0, row = 0
        for (const back of [false, true]) {
            const words = all.filter(w => Backing.inside(line.parts, w.a) === back)
            if (words.length === 0) continue
            const m = back ? backMetrics : metrics, rowH = m.height
            if (back && top > 0) top += 0.06 * line.pixel
            const placed = [], widths = [0]
            let x = 0, r = 0
            for (let i = 0; i < words.length; i++) {
                const start = words[i] === all[0] ? 0 : words[i].a
                const end = Math.min(i + 1 < words.length ? words[i + 1].a : line.text.length,
                    Backing.edge(line.parts, words[i].a, line.text.length))
                const raw = line.text.slice(start, end).replace(/[()\uff08\uff09]/g, "")
                const t = raw.trim()
                if (t === "") continue
                const w = m.advanceWidth(t)
                if (x > 0 && x + w > line.width) { r++; x = 0; widths.push(0) }
                placed.push({ text: t, from: words[i].from, to: words[i].to, w: w, row: row + r, y: top + r * rowH,
                    x: x, back: back, rowH: rowH, at: r })
                widths[r] = x + w
                x += w + (/\s$/.test(raw) ? m.advanceWidth(" ") : 0)
            }
            for (const p of placed) {
                const room = line.width - widths[p.at], left = line.classic ? room / 2 : line.rtl ? room : 0
                p.x = line.rtl ? left + widths[p.at] - p.x - p.w : left + p.x
                out.push(p)
            }
            if (placed.length > 0) { top += (r + 1) * rowH; row += r + 1 }
        }
        return { words: out, height: out.length > 0 ? top : 0 }
    }

    // Whether a point of this line is on its words, with a little room around them
    function hits(x: real, y: real): bool {
        const all = line.layout.words
        if (line.gap || !line.near || all.length === 0) return false
        const room = 0.2 * line.pixel
        const left = Math.min(...all.map(w => w.x)), right = Math.max(...all.map(w => w.x + w.w))
        return x >= left - room && x <= right + room && y >= -room && y <= line.layout.height + room
    }

    Item {
        id: words
        width: parent.width
        height: line.layout.height
        visible: !line.gap && line.near
        transformOrigin: line.classic ? Item.Top : line.rtl ? Item.TopRight : Item.TopLeft
        scale: 0.96 + 0.04 * line.lit
        layer.enabled: words.visible && line.blur > 0.02
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: line.blur
            blurMax: 24
        }

        // A swelling word takes the room it needs: it and the words after it in its row move on, so the row keeps its
        // start and nothing overlaps. Classic: half of it each way, so the row stays centred
        function shift(index: int): real {
            void sung.count // again once every word is there
            const all = line.layout.words, row = all[index].row
            let s = 0
            for (let j = 0; j < all.length; j++) {
                if (all[j].row !== row) continue
                const e = sung.itemAt(j)
                if (line.classic) s += j === index ? 0 : (j < index ? 0.5 : -0.5) * (e?.extra ?? 0)
                else if (j <= index) s += (j === index ? e?.lead : e?.extra) ?? 0
            }
            return line.rtl ? -s : s
        }
        Repeater {
            id: sung
            model: line.layout.words
            LyricWord {
                id: one
                required property var modelData
                required property int index
                x: one.modelData.x + words.shift(one.index)
                y: one.modelData.y
                width: one.modelData.w
                height: one.modelData.rowH
                advance: one.modelData.w
                text: one.modelData.text
                from: one.modelData.from
                to: one.modelData.to
                pixel: one.modelData.back ? line.backPixel : line.pixel
                songTime: line.songTime
                lit: line.lit
            }
        }
    }

    // ── Nobody sings: three dots light up in turn while they breathe, then shrink away as the singing comes back ──
    Row {
        id: trio
        x: line.classic ? (line.width - trio.width) / 2 : line.rtl ? line.width - trio.width : 0
        y: (line.extent - trio.height) / 2
        visible: line.gap && line.dots > 0.01
        opacity: line.dots
        spacing: line.dot * 0.7
        transformOrigin: line.classic ? Item.Center : line.rtl ? Item.Right : Item.Left
        readonly property real part: line.gap && line.entry.until > line.entry.time
            ? Math.max(0, Math.min(1, (line.songTime - line.entry.time) / (line.entry.until - line.entry.time))) : 0
        readonly property real leaving: line.gap ? LyricsMath.smooth(1 - (line.entry.until - line.songTime) / 0.6) : 0
        scale: (1 + 0.08 * Math.sin(line.songTime * Math.PI * 1.2)) * (1 - trio.leaving)
        Repeater {
            model: 3
            Rectangle {
                id: light
                required property int index
                readonly property real lit: LyricsMath.smooth(trio.part * 3.3 - light.index)
                width: line.dot
                height: width
                radius: width / 2
                color: FamilyStyle.onMedia
                opacity: 0.3 + 0.7 * light.lit
            }
        }
    }
}
