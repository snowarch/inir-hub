pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.common
import qs.modules.ansi.style
import qs.modules.ansi.state

// The wallpapers over the whole screen: slats, a map or a tuner over the same shelf of pictures. The line above finds one
// by its name, goes into a folder and changes from one way of looking to another.
FocusScope {
    id: root
    property bool open: false
    property int top0: 0
    property int bottom0: 0
    signal finished()

    readonly property string look: AnsiState.gallery
    readonly property bool idle: way.item?.idle ?? false
    readonly property var blurs: (head.blurs ? [head.region] : []).concat(Array.from(way.item?.blurs ?? []))
    // Words worth a key each; what does not fit is left out whole.
    readonly property string hints: Tui.say(["⏎ " + Translation.tr("Wear"), "^s " + Translation.tr("Style"), "^f " + (Wallpapers.isFavorite(shelf.here) ? "-" : "+") + "♥", "^r " + Translation.tr("Random"),
        AnsiState.webOffered ? "^w " + Translation.tr("Web") : "", "^d " + Translation.tr("Dark or light")].filter(hint => hint.length > 0).join("  "))
    // A folder under the keys, by its place among the words of the line.
    property int door: -1
    readonly property var doors: [{ up: true, label: "../" }].concat(Wallpapers.favorites.length > 0 ? [{ hearts: true, label: "♥" }] : [])
        .concat(Array.from(shelf.folders).map(path => ({ path: path, label: shelf.nameOf(path) + "/" })))

    function through(door: var): void {
        find.clear()
        shelf.words = ""
        root.door = -1
        if (door.up) shelf.leave()
        else if (door.hearts) { shelf.landing = true; shelf.hearts = !shelf.hearts }
        else shelf.enter(door.path)
    }
    function key(event: var): bool {
        const ctrl = event.modifiers & Qt.ControlModifier
        if (event.key === Qt.Key_Escape) {
            if (find.text.length > 0) { find.clear(); shelf.words = "" } else root.finished()
            return true
        }
        if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
            const by = event.key === Qt.Key_Tab ? 1 : -1
            root.door = root.door + by >= root.doors.length ? -1 : root.door + by < -1 ? root.doors.length - 1 : root.door + by
            return true
        }
        if (root.door >= 0 && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) { root.through(root.doors[root.door]); return true }
        root.door = -1
        if (ctrl) switch (event.key) {
        case Qt.Key_S: AnsiState.wearGallery(AnsiState.galleries[(AnsiState.galleries.indexOf(root.look) + 1) % AnsiState.galleries.length]); return true
        case Qt.Key_W: AnsiState.browseWeb(); return true
        case Qt.Key_R: shelf.dice(); return true
        case Qt.Key_F: shelf.heart(); return true
        case Qt.Key_D: MaterialThemeLoader.setDarkMode(!Appearance.m3colors.darkmode); return true
        }
        if (way.item?.key(event)) return true
        switch (event.key) {
        case Qt.Key_Return: case Qt.Key_Enter: shelf.wear((event.modifiers & Qt.ShiftModifier) !== 0); return true
        case Qt.Key_Home: shelf.go(0); return true
        case Qt.Key_End: shelf.go(shelf.files.length - 1); return true
        case Qt.Key_Backspace: if (find.text.length === 0) { shelf.leave(); return true }
        }
        return false
    }

    Keys.onPressed: event => event.accepted = root.key(event)
    function take(): void {
        const asked = AnsiState.asked
        if (!asked) return
        AnsiState.asked = null
        shelf.hearts = asked.source === "favorites"
        find.text = asked.words
        shelf.words = asked.words
    }
    Connections { target: AnsiState; function onAskedChanged(): void { Qt.callLater(root.take) } }
    Component.onCompleted: root.take()

    Shelf { id: shelf; open: root.open; output: AnsiState.output; onWorn: stays => { if (!stays) root.finished() } }

    Showing {
        anchors.fill: parent
        source: way.item?.backdrop ?? ""
        noisy: way.item?.noisy ?? false
        opacity: root.open && String(source).length > 0 ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Tui.ms(240) } }
    }
    TScan { anchors.fill: parent; visible: strength > 0 && root.open }
    Loader {
        id: way
        anchors.fill: parent
        anchors.topMargin: root.top0 + (root.look === "tuner" ? 0 : Tui.ch + Tui.cw * 2)
        sourceComponent: ({ slats: slats, map: map, tuner: tuner })[root.look] ?? null
        onLoaded: {
            item.shelf = shelf
            item.open = Qt.binding(() => root.open)
            item.foot = Qt.binding(() => root.bottom0)
            item.hints = Qt.binding(() => root.hints)
        }
    }
    Component { id: slats; Slats {} }
    Component { id: map; PictureMap {} }
    Component { id: tuner; Tuner {} }

    Rectangle {
        x: Tui.snapW((parent.width - width) / 2)
        y: Tui.snapH(parent.height / 2)
        visible: bare.shown && root.open
        width: (bare.say.length + 4) * Tui.cw
        height: Tui.ch
        color: Tui.bg
        // A folder says it is empty once it had time to be read.
        Timer { id: bare; property bool shown: false; readonly property bool empty: shelf.files.length === 0; property string say: Tui.say(shelf.wanted.length > 0 ? Translation.tr("Nothing like that") : Translation.tr("No wallpapers in this folder")); interval: 350; running: bare.empty; onTriggered: bare.shown = true; onEmptyChanged: if (!bare.empty) bare.shown = false }
        TText { x: Tui.cw * 2; say: bare.say; color: Tui.soft }
    }

    TReveal {
        id: head
        open: root.open && !root.idle
        x: Tui.cw
        y: root.top0
        // The tuner writes its number at the other end.
        width: Tui.snapW(root.width) - Tui.cw * 2 - (root.look === "tuner" ? Tui.cw * 34 : 0)
        height: Tui.ch + Tui.cw
        TBox { anchors.fill: parent; tight: true }
        Item {
            x: Tui.cw * 2
            y: Math.round(Tui.cw / 2)
            width: parent.width - Tui.cw * 4
            height: Tui.ch
            TField {
                id: find
                width: Tui.cw * 26
                focus: true
                placeholder: Translation.tr("Search this folder")
                onEdited: text => shelf.words = text
                input.Keys.priority: Keys.BeforeItem
                // The field answers the arrows and Enter by itself, so they come here first.
                input.Keys.forwardTo: [root]
                Component.onCompleted: input.forceActiveFocus()
            }
            ListView {
                id: line
                x: find.width + Tui.cw * 2
                width: Math.max(0, ways.x - x - Tui.cw * 2)
                height: Tui.ch
                orientation: ListView.Horizontal
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: root.doors
                currentIndex: root.door
                highlightMoveDuration: Tui.ms(120)
                delegate: TButton {
                    required property var modelData
                    required property int index
                    plain: true
                    raw: true
                    focusable: false
                    label: modelData.label
                    on: index === root.door || modelData.hearts === true && shelf.hearts
                    onClicked: root.through(modelData)
                }
            }
            TSegmented {
                id: ways
                x: parent.width - width
                width: implicitWidth
                focusable: false
                accessibleName: Translation.tr("Style")
                options: AnsiState.galleries.map(name => ({ value: name, label: AnsiState.galleryNames[name] }))
                current: root.look
                onPicked: value => AnsiState.wearGallery(value)
            }
        }
    }
}
