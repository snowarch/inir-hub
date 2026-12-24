pragma ComponentBehavior: Bound

// One word of a sung line, the way Apple Music sings it. A word not sung yet waits faint; the word being sung fills
// from left to right and floats up a little, and stays lit and raised while its line is sung. On the sung line every
// word swells letter by letter as it is sung, each letter making room for itself: a quick word a little and quickly,
// a held one slower and bigger, and it stays swollen and glows while it is held. Then it settles.
// Everything here follows the song's clock, so a paused song or a dragged song bar shows the right moment.

import QtQuick
import QtQuick.Effects
import qs.modules.common
import "root:modules/common/functions/LyricsMath.js" as LyricsMath

Item {
    id: word

    property string text
    property real from: 0
    property real to: 0
    property real songTime: 0
    property real lit: 1         // 1 on the line being sung; down to 0 as that line moves on
    property int pixel: 64
    property real advance: 0     // its width as laid out

    readonly property real faint: 0.38
    readonly property real span: Math.max(0.001, word.to - word.from)
    readonly property real since: word.songTime - word.from
    readonly property real progress: word.since <= 0 ? 0 : Math.min(1, word.since / word.span)

    // Floats up as it is sung, eased over the word; down again as the line moves on
    readonly property real rise: {
        if (word.since <= 0) return 0
        const u = Math.min(1, word.since / Math.max(0.5, Math.min(1.2, word.span))), v = 1 - u
        return (1 - v * v * v) * word.lit
    }

    // ── Held words swell letter by letter ──
    readonly property var letters: Array.from(word.text)
    function splittable(s: string): bool {
        // Letters drawn one by one must not need their neighbours: no joined scripts, no combining marks
        for (const ch of s) {
            const c = ch.codePointAt(0)
            if (c >= 0x0300 && c <= 0x036f) return false
            if (c >= 0x0590 && !LyricsMath.isCjk(c)) return false
        }
        return true
    }
    // Drawn letter by letter while its line is sung (other lines keep whole words: lighter, and they hold still)
    readonly property bool lettered: word.lit > 0.01 && word.letters.length >= 1 && word.letters.length <= 14
        && word.splittable(word.text)
    readonly property bool held: word.lettered && word.span >= 0.75 // held: it also glows
    // A quick word swells a little, one held two and a half seconds fully
    readonly property real strength: 0.45 + 0.55 * LyricsMath.smooth((word.span - 0.2) / 2.3)
    readonly property real glow: {
        if (!word.held || word.since <= 0) return 0
        const up = LyricsMath.smooth(word.since / 0.3)
        const down = 1 - LyricsMath.smooth((word.songTime - word.to) / 0.6)
        return word.strength * up * down * word.lit
    }

    FontMetrics {
        id: metrics
        font.family: FamilyStyle.fontMain
        font.pixelSize: word.pixel
        font.weight: FamilyStyle.weight(Font.Bold)
        font.hintingPreference: Font.PreferNoHinting
    }
    // Each letter's place in the word, kerning kept: the width of what comes before it
    readonly property var letterX: {
        const out = []
        let before = ""
        for (const ch of word.letters) { out.push(metrics.advanceWidth(before)); before += ch }
        return out
    }
    readonly property var letterW: word.letters.map((ch, i) =>
        metrics.advanceWidth(word.letters.slice(0, i + 1).join("")) - word.letterX[i])
    // How swollen each letter is now. Each one swells as it lights up, slower the longer the word is held, eases a
    // little once the next ones take over, stays up while the word is held, and settles with the others at its end.
    readonly property var swell: {
        if (!word.lettered) return []
        const n = word.letters.length, s = LyricsMath.smooth
        const ramp = Math.max(0.22, Math.min(1.2, word.span * 1.5 / n))
        const end = 1 - s((word.songTime - word.to + 0.1) / 0.55)
        return word.letters.map((ch, i) => {
            const at = word.songTime - (word.from + word.span * i / n)
            if (at <= 0) return 0
            return s(at / ramp) * (1 - 0.3 * s((at - ramp) / (ramp * 1.5))) * end
        })
    }
    readonly property real most: 0.22 // how much bigger a letter gets at its fullest
    readonly property var grow: word.swell.map((a, i) => word.most * word.strength * a * word.lit * word.letterW[i])
    // How much wider the word is now; its line moves its neighbours aside by this much
    readonly property real extra: word.grow.reduce((sum, g) => sum + g, 0)
    // A letter grows about its middle and pushes the letters beyond it away from the middle of the word
    function push(i: int): real {
        const m = (word.letters.length - 1) / 2
        if (i === m) return 0
        const dir = i > m ? 1 : -1
        let s = word.grow[i] / 2
        for (let j = i - dir; dir > 0 ? j >= m : j <= m; j -= dir) s += j === m ? word.grow[j] / 2 : word.grow[j]
        return dir * s
    }

    // How much of that is on its left: the letters sung first swell first
    readonly property real lead: word.grow.length > 0 ? word.grow[0] / 2 - word.push(0) : 0

    // Room around it for the swell and the glow, which a layer would otherwise cut off
    readonly property real pad: word.lettered ? Math.round(0.4 * word.pixel) : 0

    component Ink: Text {
        // Drawn from a distance field, not as a picture of the letter at one size: a swelling letter stays sharp.
        // Unhinted, so letters drawn one by one sit where the whole word would put them.
        renderType: Text.QtRendering
        color: FamilyStyle.onMedia
        font.family: FamilyStyle.fontMain
        font.pixelSize: word.pixel
        font.weight: FamilyStyle.weight(Font.Bold)
        font.hintingPreference: Font.PreferNoHinting
    }

    Item {
        id: body
        x: -word.pad
        y: -word.pad - 0.055 * word.pixel * word.rise
        width: word.advance + 2 * word.pad
        height: word.height + 2 * word.pad

        layer.enabled: word.glow > 0.01
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "white"
            shadowOpacity: Math.min(1, 0.85 * word.glow)
            shadowBlur: 0.8
            blurMax: 24
            shadowHorizontalOffset: 0
            shadowVerticalOffset: 0
        }

        // ── An ordinary word: faint, then lit from the left with a soft edge ──
        Item {
            id: plain
            x: word.pad
            y: word.pad
            width: word.advance
            height: word.height
            visible: !word.lettered

            Ink { text: word.text; opacity: word.faint }

            readonly property real edge: 0.55 * word.pixel
            readonly property real reach: word.progress * (word.advance + plain.edge) - plain.edge
            Item {
                width: Math.max(0, Math.min(word.advance, plain.reach))
                height: plain.height
                clip: true
                visible: word.progress > 0
                opacity: word.lit
                Ink { text: word.text }
            }
            Repeater {
                id: feather
                readonly property int steps: 10
                model: word.progress > 0 && word.progress < 1 && !word.lettered ? feather.steps : 0
                Item {
                    id: strip
                    required property int index
                    readonly property real start: Math.max(0, plain.reach + plain.edge * strip.index / feather.steps)
                    x: strip.start
                    width: Math.max(0, Math.min(word.advance, plain.reach + plain.edge * (strip.index + 1) / feather.steps) - strip.start)
                    height: plain.height
                    clip: true
                    opacity: word.lit * (1 - (strip.index + 0.5) / feather.steps)
                    Ink { x: -strip.start; text: word.text }
                }
            }
        }

        // ── On the sung line: letter by letter ──
        Repeater {
            model: word.lettered ? word.letters.length : 0
            Ink {
                id: letter
                required property int index
                readonly property real swell: word.swell[letter.index] ?? 0
                readonly property real fill: Math.max(0, Math.min(1, word.progress * word.letters.length - letter.index))
                x: word.pad + (word.letterX[letter.index] ?? 0) + word.push(letter.index)
                y: word.pad - 0.05 * word.pixel * word.strength * letter.swell * word.lit
                text: word.letters[letter.index]
                transformOrigin: Item.Bottom
                scale: 1 + word.most * word.strength * letter.swell * word.lit
                opacity: word.faint + (1 - word.faint) * LyricsMath.smooth(letter.fill) * word.lit
            }
        }
    }
}
