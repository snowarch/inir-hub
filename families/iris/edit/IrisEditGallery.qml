pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.settings
import qs.modules.iris.components

// The widgets, in one row under the desktop they go to: every aisle one after another, its name over the row leading to
// it. A click puts one on the desktop, a pull puts it where the hand lets go, and the row stays for the next one.
// It stands on the page's ground with no plate. Typing anywhere in it searches, in the line's own field.
FocusScope {
    id: root

    property var entries: []
    property var categories: []
    property var categoryNames: ({})
    property int enabledCount: 0
    property var enabledOf: key => false
    property var portraits: null
    property Item carrier: null
    property Item ghostLayer: null
    // Only the ones on the desktop.
    property bool onlyOut: false
    property bool confirmingClear: false
    // A widget of the desktop is held over the row: let go, it comes off.
    property bool receiving: false
    // What the line's field holds, and whether it is being typed in.
    property string query: ""
    property bool searching: false
    signal typed(string what)
    signal searchLeft()
    signal searchWanted()
    readonly property real d: IrisStyle.density
    // `byKeys`: taken with Enter, so the arrows stay with the row.
    signal taken(Item tile, bool byKeys)
    signal putBack(Item tile)
    signal cleared()
    signal settled()

    function enter(): void {
        const first = root.tiles()[0]
        if (!first) return
        first.forceActiveFocus(Qt.TabFocusReason)
        root.reveal(first)
    }
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Down || event.key === Qt.Key_Right) { root.enter(); event.accepted = true; return }
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) return
        if (!/^[^\s\x00-\x1f\x7f]+$/.test(event.text)) return
        root.typed(event.text)
        event.accepted = true
    }
    function stepBack(): bool {
        if (root.confirmingClear) { root.confirmingClear = false; return true }
        if (root.onlyOut) { root.onlyOut = false; return true }
        return false
    }
    // With nothing left out there the row goes back to everything.
    onEnabledCountChanged: if (root.enabledCount === 0) root.onlyOut = false
    onOnlyOutChanged: {
        root.confirmingClear = false
        root.rewind()
    }

    readonly property string wanted: root.query.trim()
    readonly property bool finding: root.wanted.length > 0
    // [{ id, entries }]: what the search found in one run, the ones out, else an aisle after another.
    readonly property var sections: {
        if (root.finding) {
            const found = root.entries.map(entry => ({ entry: entry, score: IrisSearch.score(root.wanted, entry) }))
                .filter(item => item.score > 0).sort((a, b) => b.score - a.score).map(item => item.entry)
            return found.length > 0 ? [{ id: "found", entries: found }] : []
        }
        if (root.onlyOut) {
            Config.revision
            const out = root.entries.filter(entry => root.enabledOf(entry.key))
            return out.length > 0 ? [{ id: "out", entries: out }] : []
        }
        return root.categories.map(id => ({ id: id, entries: root.entries.filter(entry => entry.category === id) }))
    }
    readonly property bool whole: !root.finding && !root.onlyOut
    onSectionsChanged: root.settled()
    onWantedChanged: root.rewind()

    // ── Where the row stands ──
    // The aisle at the row's head, or the one asked for last while the row cannot bring it there.
    property string place: root.categories[0] ?? ""
    property bool led: false
    readonly property real end: Math.max(0, view.contentWidth - view.width)
    function clampX(x: real): real { return Math.max(0, Math.min(root.end, x)) }
    function rewind(): void {
        slide.stop()
        view.contentX = 0
        root.place = root.categories[0] ?? ""
    }
    function slideTo(x: real): void {
        slide.stop()
        slide.to = root.clampX(x)
        slide.start()
    }
    function readPlace(): void {
        if (!root.whole || root.led) return
        let at = root.categories[0] ?? ""
        for (let i = 0; i < sectionList.count; i++) {
            const item = sectionList.itemAt(i)
            if (item && item.x <= view.contentX + view.width * 0.3) at = item.modelData.id
        }
        root.place = root.end > 0 && view.contentX >= root.end - 1 ? root.categories[root.categories.length - 1] : at
    }
    function lead(id: string): void {
        root.searchLeft()
        root.onlyOut = false
        for (let i = 0; i < sectionList.count; i++) {
            const item = sectionList.itemAt(i)
            if (item?.modelData.id !== id) continue
            root.led = true
            root.place = id
            root.slideTo(i === 0 ? 0 : item.x + item.lead)
        }
    }
    NumberAnimation {
        id: slide
        target: view
        property: "contentX"
        duration: IrisStyle.duration(320)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: IrisStyle.morphCurve
        onFinished: root.settled()
    }

    // Every tile on show, in reading order.
    function tiles(): var {
        const out = []
        for (let i = 0; i < sectionList.count; i++)
            for (const child of (sectionList.itemAt(i)?.run.children ?? [])) if (child.key !== undefined && child.visible) out.push(child)
        return out
    }
    function tileRect(tile: Item): rect {
        const at = tile.picture.mapToItem(null, 0, 0)
        const left = view.mapToItem(null, 0, 0).x
        const w = tile.picture.width
        return Qt.rect(Math.max(left, Math.min(left + view.width - w, at.x)), at.y, w, tile.picture.height)
    }
    function reveal(tile: Item): void {
        const x = tile.mapToItem(view.contentItem, 0, 0).x
        const pad = Math.round(48 * root.d)
        root.led = false
        const from = slide.running ? slide.to : view.contentX
        root.slideTo(Math.max(x + tile.width + pad - view.width, Math.min(from, x - pad)))
    }
    function walk(from: Item, step: int): void {
        const all = root.tiles()
        const to = all[all.indexOf(from) + step] ?? null
        if (!to) return
        to.forceActiveFocus(Qt.TabFocusReason)
        root.reveal(to)
    }

    // A small key of the head: a word, a glyph where there is one, a count where it counts.
    component HeadKey: IrisButton {
        id: key
        property string glyph: ""
        property string label: ""
        property int count: -1
        property bool wordless: false
        implicitHeight: head.height
        implicitWidth: keyRow.implicitWidth + Math.round(24 * root.d)
        buttonRadius: IrisStyle.capsule(height)
        buttonRadiusPressed: buttonRadius
        quiet: true
        Accessible.name: key.label
        Row {
            id: keyRow
            anchors.centerIn: parent
            spacing: Math.round(8 * root.d)
            MaterialSymbol {
                visible: key.glyph.length > 0
                anchors.verticalCenter: parent.verticalCenter
                text: key.glyph
                fill: key.selected ? 1 : 0
                iconSize: Math.round(17 * root.d)
                color: key.foreground
            }
            IrisText {
                visible: !key.wordless
                anchors.verticalCenter: parent.verticalCenter
                text: key.label
                color: key.foreground
                font.pixelSize: IrisStyle.typeLabel
                font.weight: IrisStyle.weight(key.selected ? Font.DemiBold : Font.Medium)
            }
            IrisText {
                visible: key.count >= 0
                anchors.verticalCenter: parent.verticalCenter
                text: key.count
                color: key.selected ? key.foreground : IrisStyle.textSecondary
                font.family: IrisStyle.fontNumbers
                font.pixelSize: IrisStyle.typeMeta
            }
        }
        Loader {
            anchors.fill: parent
            active: key.wordless
            sourceComponent: StyledToolTip { text: key.label; position: "top"; extraVisibleCondition: key.buttonHovered }
        }
    }

    // An aisle's name as a heading that is also the way to it: the one at the row's head in full ink.
    component Aisle: IrisButton {
        id: aisle
        implicitHeight: head.height
        implicitWidth: aisleName.implicitWidth + Math.round(20 * root.d)
        buttonRadius: IrisStyle.capsule(height)
        buttonRadiusPressed: buttonRadius
        quiet: true
        colBackgroundToggled: "transparent"
        colBackgroundToggledHover: "transparent"
        colBackgroundHover: "transparent"
        Accessible.name: aisleName.text
        property alias label: aisleName.text
        IrisText {
            id: aisleName
            anchors.centerIn: parent
            color: aisle.selected ? IrisStyle.text : aisle.buttonHovered ? IrisStyle.textSecondary : IrisStyle.textTertiary
            Behavior on color { ColorAnimation { duration: IrisStyle.duration(140); easing.type: IrisStyle.feedbackEasing } }
            font.family: IrisStyle.fontTitle
            font.pixelSize: IrisStyle.typeTitle
            font.weight: IrisStyle.weight(Font.Bold)
        }
    }

    RowLayout {
        id: head
        x: Math.round(view.lead - 10 * root.d)
        width: parent.width - x - view.pad
        height: Math.round(34 * root.d)
        spacing: Math.round(6 * root.d)
        // On a narrow screen the key for what is out gives up its word before the aisles lose theirs.
        readonly property bool tight: aisles.implicitWidth + Math.round(320 * root.d) > width

        Row {
            id: aisles
            Repeater {
                model: root.categories
                delegate: Aisle {
                    required property string modelData
                    label: root.categoryNames[modelData] ?? modelData
                    selected: root.whole && root.place === modelData
                    onClicked: root.lead(modelData)
                }
            }
        }
        Item { Layout.fillWidth: true }
        // Clearing asks once, in the same place.
        HeadKey {
            visible: root.onlyOut && root.confirmingClear
            label: Translation.tr("Cancel")
            onClicked: root.confirmingClear = false
        }
        HeadKey {
            visible: root.onlyOut && root.enabledCount > 0
            label: Translation.tr("Clear")
            danger: true
            quiet: !root.confirmingClear
            emphasized: root.confirmingClear
            onClicked: {
                if (!root.confirmingClear) { root.confirmingClear = true; return }
                root.confirmingClear = false
                root.cleared()
            }
        }
        HeadKey {
            glyph: "desktop_windows"
            label: Translation.tr("On the desktop")
            count: root.enabledCount
            wordless: head.tight
            selected: root.onlyOut && !root.finding
            colBackground: IrisStyle.fillQuiet
            colBackgroundHover: IrisStyle.fill
            Accessible.checkable: true
            Accessible.checked: selected
            onClicked: {
                const on = root.onlyOut && !root.finding
                root.searchLeft()
                root.onlyOut = !on
            }
        }
    }

    Flickable {
        id: view
        readonly property real pad: Math.round(6 * root.d)
        // The row starts where the desktop's own edge falls in, not at the screen's.
        readonly property real lead: Math.round(24 * root.d)
        x: 0
        y: head.height
        width: root.width
        height: root.height - y
        contentWidth: row.width + 2 * lead
        contentHeight: height
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        interactive: !(root.carrier?.carrying ?? false)
        clip: true
        opacity: root.receiving ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: IrisStyle.duration(160); easing.type: IrisStyle.feedbackEasing } }
        onContentXChanged: root.readPlace()
        onContentWidthChanged: if (view.contentX > root.end) view.contentX = root.end
        onMovementStarted: { slide.stop(); root.led = false }
        onMovementEnded: root.settled()
        layer.enabled: edge.active
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: edge.mask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                root.led = false
                const sideways = Math.abs(event.angleDelta.x) > Math.abs(event.angleDelta.y)
                // A touchpad is followed 1:1; a wheel has no phase and moves a notch at a time.
                if (event.phase !== Qt.NoScrollPhase && (event.pixelDelta.x !== 0 || event.pixelDelta.y !== 0)) {
                    slide.stop()
                    view.contentX = root.clampX(view.contentX - (sideways ? event.pixelDelta.x : event.pixelDelta.y))
                    settle.restart()
                } else {
                    root.slideTo((slide.running ? slide.to : view.contentX) - (sideways ? event.angleDelta.x : event.angleDelta.y) / 120 * 220 * root.d)
                }
                event.accepted = true
            }
        }
        Timer { id: settle; interval: 160; onTriggered: root.settled() }

        Row {
            id: row
            // Over the pictures, room for the key and the ring they grow under the hand.
            x: view.lead
            y: Math.round(12 * root.d)
            height: view.height - y
            Repeater {
                id: sectionList
                model: ScriptModel { objectProp: "id"; values: root.sections }
                delegate: Item {
                    id: section
                    required property var modelData
                    required property int index
                    readonly property Item run: tileRow
                    // Aisles stand apart by a longer rest.
                    readonly property real lead: section.index > 0 ? Math.round(40 * root.d) : 0
                    width: section.lead + tileRow.width
                    height: row.height
                    Row {
                        id: tileRow
                        x: section.lead
                        height: parent.height
                        spacing: Math.round(16 * root.d)
                        Repeater {
                            model: ScriptModel { objectProp: "key"; values: section.modelData.entries }
                            delegate: IrisGalleryTile {
                                id: tile
                                required property int index
                                height: tileRow.height
                                pictureUrl: root.portraits?.url(tile.key) ?? ""
                                bare: root.portraits?.bare[tile.key] ?? false
                                pale: root.portraits?.pale[tile.key] ?? !IrisStyle.light
                                live: DesktopEditStage.pictures[tile.key] ?? null
                                on: root.enabledOf(tile.key)
                                marked: root.finding && root.searching && tile.index === 0
                                spoken: !root.whole
                                carrier: root.carrier
                                ghostLayer: root.ghostLayer
                                onTaken: byKeys => root.taken(tile, byKeys)
                                onPutBack: if (tile.on) root.putBack(tile)
                                Keys.onLeftPressed: root.walk(tile, -1)
                                Keys.onRightPressed: root.walk(tile, 1)
                                Keys.onUpPressed: root.searchWanted()
                            }
                        }
                    }
                }
            }
        }
    }
    IrisScrollEdge {
        id: edge
        anchors.fill: view
        flick: view
        horizontal: true
        blurs: false
        reach: Math.round(48 * root.d)
    }
    IrisText {
        anchors.centerIn: view
        visible: root.sections.length === 0 && !root.receiving
        width: Math.min(implicitWidth, view.width)
        elide: Text.ElideRight
        text: root.finding ? Translation.tr("No widget is called “%1”").arg(root.wanted) : Translation.tr("Nothing matches")
        color: IrisStyle.textSecondary
        font.pixelSize: IrisStyle.typeBody
    }
    Row {
        anchors.centerIn: view
        spacing: Math.round(8 * root.d)
        visible: opacity > 0.01
        opacity: root.receiving ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: IrisStyle.duration(160); easing.type: IrisStyle.feedbackEasing } }
        MaterialSymbol {
            anchors.verticalCenter: parent.verticalCenter
            text: "remove_circle"
            fill: 1
            iconSize: Math.round(20 * root.d)
            color: IrisStyle.danger
        }
        IrisText {
            anchors.verticalCenter: parent.verticalCenter
            text: Translation.tr("Let go to take it out")
            font.pixelSize: IrisStyle.typeBody
            font.weight: IrisStyle.weight(Font.DemiBold)
        }
    }
}
