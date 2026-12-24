import QtQuick
import Quickshell
import qs.services
import qs.modules.iris.settings
import qs.modules.iris.style
import qs.modules.iris.prism.core
import qs.modules.iris.prism.model
import qs.modules.iris.prism.controls

// A group's rows as a record's tracks: one card, a hairline between lines, under the group's name (FolioGroup). Two
// fields of one part (text, levels, short choices) stand side by side with the name over the control where the card is
// wide enough, and two switches share a line; everything else takes the whole width. A part of the group is a card of
// its own under its caption.
Item {
    id: root
    property bool ready: false
    readonly property bool reading: root.visible || !root.ready
    Component.onCompleted: root.ready = true
    property string title: ""
    property var rows: []
    property bool editable: true
    property bool searchResults: false
    property string flashPath: ""
    // Search and Changes: a press on a row's name opens it where it lives.
    signal reach(var row)
    // The group's master row, whose name the head already says: it shows its control alone.
    property string headlessKey: ""

    readonly property real inner: root.width - 2 * PrismTheme.cardPad
    readonly property bool twoUp: !root.searchResults && root.width >= PrismTheme.dp(640)
    readonly property real half: Math.floor(root.width / 2)
    readonly property real halfInner: root.half - 2 * PrismTheme.cardPad
    readonly property real controlWidth: root.compact ? root.inner : Math.min(PrismTheme.dp(300), root.inner * 0.4)
    // A folder on the shelf: too narrow for a control beside its name.
    property bool compact: false

    // Two fields of one part side by side, two switches on one line; the rest alone. A field is what draws its control
    // under its name well: text, a level, a hue, a choice of a few short names.
    function shapeOf(row: var): string {
        const kind = String(row.kind ?? "")
        if (kind === "switch") return "switch"
        if (kind === "range" || kind === "hue" || kind === "text") return "field"
        if (kind === "choice" && !row.spec?.cards && !row.spec?.flags) {
            const choices = PrismModel.choicesOf(row)
            if (choices.length >= 2 && choices.length <= 4 && !choices.some(choice => choice.swatch !== undefined && choice.swatch !== null)) return "field"
        }
        return ""
    }
    readonly property var retained: ({ lines: [] })
    readonly property var lines: {
        if (!root.reading) return root.retained.lines
        const out = []
        const list = root.rows
        for (let i = 0; i < list.length; i++) {
            const row = list[i]
            const next = list[i + 1]
            // The head's own row has no name over it: beside a named one the two controls would sit on different lines.
            const shape = root.twoUp && String(row.key) !== root.headlessKey ? root.shapeOf(row) : ""
            if (shape.length > 0 && next && root.shapeOf(next) === shape && String(next.spec?.part ?? "") === String(row.spec?.part ?? "")) {
                out.push({ key: row.key + "+" + next.key, rows: [row, next], shape: shape, first: i })
                i++
            } else out.push({ key: row.key, rows: [row], shape: "", first: i })
        }
        // Where a card starts and ends: a part is a card of its own.
        const partOf = line => String(line.rows[0].spec?.part ?? "")
        for (let i = 0; i < out.length; i++) {
            out[i].opens = i === 0 || !root.searchResults && partOf(out[i]) !== partOf(out[i - 1])
            if (i > 0) out[i - 1].closes = out[i].opens
            out[i].closes = i === out.length - 1
        }
        const previous = root.retained.lines
        let same = out.length === previous.length
        for (let i = 0; i < out.length; i++) {
            const a = out[i], b = previous[i]
            if (b && a.key === b.key && a.shape === b.shape && a.first === b.first && a.opens === b.opens && a.closes === b.closes
                && a.rows.length === b.rows.length && a.rows.every((row, j) => row === b.rows[j])) out[i] = b
            else same = false
        }
        if (same) return previous
        root.retained.lines = out
        return out
    }

    implicitHeight: body.implicitHeight

    Column {
        id: body
        width: root.width

        // A write changes Config.revision and with it every row list; the model keys lines by their rows' `key` so a
        // value changing keeps every row's delegate (a plain array rebuilt the whole page on each click, and a handler
        // still running in a row that was gone read "root is not defined").
        Repeater {
            model: ScriptModel { objectProp: "key"; values: root.lines }
            delegate: Column {
                id: entry
                required property var modelData
                required property int index
                width: body.width
                spacing: 0
                readonly property string part: String(entry.modelData.rows[0].spec?.part ?? "")
                // A search's hits come from many groups: a part's caption there would name one group's inside.
                // A part named as its folder already is says nothing twice.
                readonly property bool partStarts: !root.searchResults && entry.part.length > 0 && entry.part !== root.title && entry.modelData.opens
                Item { visible: entry.modelData.opens && entry.index > 0 && !entry.partStarts; width: 1; height: PrismTheme.dp(8) }
                PrismText {
                    visible: entry.partStarts
                    x: PrismTheme.dp(6)
                    topPadding: PrismTheme.dp(entry.index === 0 ? 0 : 16)
                    bottomPadding: PrismTheme.dp(8)
                    width: parent.width - 2 * x
                    text: Translation.tr(entry.part)
                    prose: true
                    color: PrismTheme.ink2
                    font.weight: Font.DemiBold
                }
                Rectangle {
                    width: body.width
                    height: pair.height
                    readonly property real corner: PrismTheme.rowRadius
                    topLeftRadius: entry.modelData.opens ? corner : 0
                    topRightRadius: topLeftRadius
                    bottomLeftRadius: entry.modelData.closes ? corner : 0
                    bottomRightRadius: bottomLeftRadius
                    color: IrisTone.card
                    Rectangle {
                        visible: !entry.modelData.opens
                        x: PrismTheme.cardPad
                        width: parent.width - x
                        height: 1
                        color: IrisTone.line
                        opacity: 0.6 // iris-literal: a hairline inside a card, under the page's own lines
                    }
                // Two rows of a line are two fixed places, never a Repeater over the line's list: the list is new on
                // every write, and a Repeater would rebuild a level under the pointer mid-drag.
                Row {
                    id: pair
                    readonly property bool paired: entry.modelData.rows.length > 1
                    readonly property bool stackedPair: paired && entry.modelData.shape === "field"
                    FolioRow {
                        id: first
                        floor: parent.paired ? second.item?.need ?? 0 : 0
                        mate: parent.stackedPair ? second.item?.nameHeight ?? 0 : 0
                        width: parent.paired ? root.half : body.width
                        row: entry.modelData.rows[0]
                        editable: root.editable
                        headless: String(row.key ?? "") === root.headlessKey && root.headlessKey.length > 0
                        stacked: parent.stackedPair
                        paired: parent.paired && !parent.stackedPair
                        compact: root.compact
                        searchResults: root.searchResults
                        controlWidth: parent.stackedPair ? root.halfInner : parent.paired ? PrismTheme.dp(64) : root.controlWidth
                        flash: root.flashPath === row.path
                        onOpenRequested: root.reach(row)
                    }
                    Loader {
                        id: second
                        active: parent.paired
                        visible: active
                        readonly property bool stackedPair: parent.stackedPair
                        sourceComponent: FolioRow {
                            width: root.half
                            floor: first.need
                            row: entry.modelData.rows[1]
                            editable: root.editable
                            stacked: second.stackedPair
                            mate: second.stackedPair ? first.nameHeight : 0
                            // The pair's two halves are one line: the same density, names and controls on one level.
                            paired: !second.stackedPair
                            compact: root.compact
                            controlWidth: second.stackedPair ? root.halfInner : PrismTheme.dp(64)
                            flash: root.flashPath === row.path
                        }
                    }
                }
                }
            }
        }
    }
}
