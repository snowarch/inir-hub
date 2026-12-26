pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.common
import qs.modules.ansi.board
import qs.modules.ansi.modules
import qs.modules.ansi.style
import "Options.js" as Options
import "../state/Layouts.js" as Layouts
import "../style/KeySigns.js" as KeySigns

// Where Settings opens: who sits here, the families, and under them panes tiled as the board's are, that the person
// splits, fills and moves with the same keys.
FocusScope {
    id: root

    required property var host
    signal pageAsked(string id)
    readonly property var opts: Config.options?.ansi?.home
    readonly property bool editing: tiles.editing
    property bool dressing: false   // the header's options are open
    property bool laying: false     // the layouts are
    readonly property var option: root.dressing ? sheet.item?.option ?? null : families.activeFocus || root.editing ? null : tiles.pane?.option ?? null
    readonly property string help: families.activeFocus ? families.help : root.editing ? Translation.tr("Drag a title onto another pane and they change places. Drag the line between two to share the room.") : tiles.pane?.help ?? ""
    function edit(): void { root.dressing = false; root.laying = false; tiles.zoomed = false; tiles.editing = !tiles.editing; tiles.take() }
    function back(): bool {
        if (root.dressing || root.laying) { root.dressing = false; root.laying = false; return true }
        return tiles.back()
    }
    function pressed(event: var): bool {
        if (!tiles.editing || event.modifiers & (Qt.ControlModifier | Qt.AltModifier)) return false
        if (event.text === "h") { root.dressing = true; return true }
        if (event.text === "l") { root.laying = true; return true }
        return false
    }
    // A key of the lower line, pressed there.
    function hinted(sign: string): void {
        const press = KeySigns.event(sign)
        if (!press) return
        if (press.key === Qt.Key_Escape) root.back()
        else if (!root.pressed(press)) tiles.pressed(press)
    }

    readonly property int rows: Tui.rows(root.height)
    readonly property int cols: Tui.cols(root.width)
    readonly property int headRows: root.opts?.head === "none" ? 2 : root.opts?.head !== "low" && root.rows >= 36 ? 12 : root.rows >= 26 ? 9 : 7
    readonly property bool named: root.opts?.families ?? true
    readonly property int bodyRow: root.headRows + (root.named ? Tui.rows(families.height) + 1 : 0)

    HomeHead {
        id: head
        visible: root.opts?.head !== "none"
        width: parent.width
        height: Math.max(7, root.headRows) * Tui.ch
        host: root.host
        THand { anchors.fill: parent; enabled: root.editing; Accessible.ignored: true; onClicked: root.dressing = !root.dressing }
    }
    TText { visible: !head.visible; x: Tui.cw * 2; label: true; say: Translation.tr("Home"); font.bold: true; color: Tui.fg }
    Row {
        visible: root.editing
        z: 1
        anchors.right: parent.right
        y: (head.visible ? root.headRows - 1 : 1) * Tui.ch
        TButton { focusable: false; hot: "h"; label: Translation.tr("Header"); on: root.dressing; onClicked: root.dressing = !root.dressing }
        TButton { focusable: false; hot: "l"; label: Translation.tr("Layouts"); on: root.laying; onClicked: root.laying = !root.laying }
    }
    FamilyLine {
        id: families
        visible: root.named
        x: Tui.cw * 2
        y: root.headRows * Tui.ch
        width: root.width - x
    }
    Tiles {
        id: tiles
        x: Tui.cw
        y: root.bodyRow * Tui.ch
        width: (root.cols - 1) * Tui.cw
        height: (root.rows - root.bodyRow) * Tui.ch
        focus: true
        loops: false
        ground: false
        part: ""
        leastCols: 40
        leastRows: 8
        offered: ModuleList.home
        within: root
        stored: Layouts.homeOf(root.opts?.tree)
        first: event => root.pressed(event)
        onWritten: tree => Config.setNestedValue("ansi.home.tree", tree)
    }

    Loader {
        id: sheet
        active: root.dressing
        z: 2
        x: Tui.cw
        y: root.headRows * Tui.ch
        width: Math.min(root.cols - 1, 100) * Tui.cw
        height: Math.min(root.rows - root.headRows, Math.ceil((item?.asks ?? 0) / Tui.ch) + 3) * Tui.ch
        onLoaded: item.forceActiveFocus()
        onActiveChanged: if (!active) tiles.take()
        sourceComponent: FocusScope {
            readonly property alias option: page.option
            readonly property real asks: page.contentHeight
            MouseArea { anchors.fill: parent }
            TFrame {
                anchors.fill: parent
                ground: true
                groundColor: Tui.bg
                focused: true
                padX: 0
                title: Translation.tr("Header")
                footerRight: "esc " + Tui.say(Translation.tr("Done"))
                pressable: true
                onHinted: root.back()
                OptionsPage { id: page; anchors.fill: parent; focus: true; host: root.host; sections: [{ title: "", rows: Options.find("home").sections[0].rows }] }
            }
        }
    }
    Loader {
        active: root.laying
        z: 2
        x: Tui.snapW((root.width - width) / 2)
        y: root.bodyRow * Tui.ch
        width: Tui.cw * (Math.max(1, Math.min(Layouts.homes.length, Math.floor((root.cols - 2) / 24))) * 24 + 2)
        onActiveChanged: if (!active) tiles.take()
        sourceComponent: PagePicker {
            title: Translation.tr("Layouts")
            templates: Layouts.homes
            onPicked: home => { tiles.reset(); Config.setNestedValue("ansi.home.tree", home.root); root.laying = false }
            onFinished: root.laying = false
        }
    }
}
