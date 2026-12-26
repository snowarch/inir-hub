pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.shared.background.edit
import qs.modules.shared.background.widgets
import qs.modules.ansi.modules
import qs.modules.ansi.state
import qs.modules.ansi.style

// Where Settings opens: who sits here, in letters as tall as the wall, the families, what this desktop is made of, each
// line a way to its page, the machine under it, and the year the person is in.
FocusScope {
    id: root

    required property var host
    signal pageAsked(string id)
    readonly property var option: null
    readonly property string help: families.activeFocus ? families.help : year.activeFocus || dates.hovered ? year.pane?.said ?? "" : list.activeFocus ? root.lines[list.currentIndex]?.note ?? "" : ""

    readonly property int rows: Tui.rows(root.height)
    readonly property int cols: Tui.cols(root.width)
    readonly property bool tall: root.rows >= 36
    readonly property int headRows: root.tall ? 12 : root.rows >= 26 ? 9 : 7
    readonly property int bodyRow: root.headRows + Tui.rows(families.height) + 1
    readonly property int room: root.rows - root.bodyRow
    readonly property bool dated: root.cols >= 64 && root.room >= 18
    readonly property int yearRows: !root.dated ? 0 : root.room >= 23 ? 11 : 8
    readonly property bool wide: root.cols >= 100

    // ── Who ─────────────────────────────────────────────────────────────
    readonly property string name: SystemInfo.displayName || SystemInfo.username
    readonly property string plain: root.name.normalize("NFD").replace(/[\u0300-\u036f]/g, "")
    // The whole name, or the first of it when it does not fit.
    readonly property string built: {
        // A letter is four cells or six, and its space.
        return [root.plain, root.plain.split(" ")[0]].find(word => /^[A-Za-z0-9 .:%-]+$/.test(word) && word.length * 5 <= root.cols - root.nameCol - 4) ?? ""
    }
    property int face: 0
    readonly property int faceCols: Math.round((root.headRows - 3) * Tui.ch / Tui.cw)
    readonly property int nameCol: root.faceCols + 5
    readonly property date now: DateTime.clock.date
    readonly property string today: [Tui.say(Translation.locale.toString(root.now, "dddd d MMMM"))]
        .concat(Weather.enabled && !String(Weather.data?.temp ?? "--").startsWith("--") ? [Weather.data.temp, Tui.say(Weather.describeWeather(Weather.data?.wCode, Weather.isNightNow()))] : [])
        .concat(Diary.on(root.now).slice(0, 1).map(event => event.title)).filter(part => String(part).length > 0).join(" · ")

    // The message of the day, as every system has one: what is true today, one of them a day.
    readonly property int changed: root.host.changed().reduce((sum, group) => sum + group.rows.length, 0)
    readonly property string message: {
        const hour = root.now.getHours()
        if (hour < 5) return Translation.tr("It is %1. Nothing you set up now will look good tomorrow.").arg(DateTime.time)
        const day = Math.round((new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate()) - new Date(root.now.getFullYear(), 0, 1)) / 86400000)
        const left = Math.round((new Date(root.now.getFullYear() + 1, 0, 1) - new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate())) / 86400000) - 1
        if (left <= 7) return Translation.tr("Days left this year: %1. Dotfiles finished: 0.").arg(left)
        const said = [Translation.tr("Nobody reads this line. Thanks for being the exception.")]
        if (DateTime.uptimeDays >= 7) said.push(Translation.tr("Days without a restart: %1. The updates are waiting, and they keep count.").arg(DateTime.uptimeDays))
        if (root.changed === 0) said.push(Translation.tr("You have not touched a single option. Perfect taste, or you have not looked yet."))
        if (root.changed >= 30) said.push(Translation.tr("Options you made yours: %1. We only hold the desktop up by now.").arg(root.changed))
        return said[day % said.length]
    }
    property real written: 0
    NumberAnimation on written { from: 0; to: 1; duration: Tui.motion > 0 ? 900 : 0 }

    // ── What this desktop is made of ────────────────────────────────────
    function some(names: var): string { return names.length > 3 ? names.slice(0, 3).join(", ") + " +" + (names.length - 3) : names.join(", ") }
    readonly property var held: {
        Config.revision
        return DesktopWidgetRegistry.entriesFor(Plugins.active).filter(entry => DesktopWidgetOptions.on(entry.key)).map(entry => Tui.say(Translation.tr(entry.name)))
            .concat(CustomWidgets.widgets.filter(entry => DesktopWidgetOptions.on("custom." + entry.id)).map(entry => entry.name))
    }
    readonly property var lines: {
        const look = AnsiState.presets.find(item => item.id === AnsiState.preset)
        const edges = [["top", "Top"], ["bottom", "Bottom"]].filter(([edge]) => root.host.read("bar." + edge + ".enable")).map(([, label]) => Tui.say(Translation.tr(label)))
        return [
            { name: Translation.tr("Look"), what: look ? Tui.say(Translation.tr(look.label)) : Tui.say(Translation.tr("Your own")), page: "looks", inks: true, note: Translation.tr("A whole look at once, yours included") },
            { name: Translation.tr("Font"), what: Tui.fontFamily.replace(/ Nerd Font.*$/, "") + " " + Tui.fontSize, page: "appearance", note: Translation.tr("Colours, lines, letters and how things are drawn") },
            { name: Translation.tr("Wallpaper"), what: FileUtils.fileNameForPath(String(Wallpapers.effectiveWallpaperPath)), page: "wallpaper", note: Translation.tr("The picture, how it changes and which apps take its colours") },
            { name: Translation.tr("Status lines"), what: edges.join(", ") || Tui.say(Translation.tr("None")), page: "bar", note: Translation.tr("What each line holds, and how it is written") },
            { name: Translation.tr("Dock"), what: Tui.say(Translation.tr(root.host.read("dock.enable") ? ({ left: "Left", right: "Right" })[root.host.read("dock.edge")] ?? "Bottom" : "Off")), page: "dock", note: Translation.tr("The apps you keep and the ones that are open") },
            { name: Translation.tr("Board"), what: root.some(AnsiState.pages.map(page => page.name)), page: "board", note: Translation.tr("The tiled desk of modules, and your own commands") },
            { name: Translation.tr("Widgets"), what: root.some(root.held) || Tui.say(Translation.tr("None")), page: "widgets", note: Translation.tr("What lives on the desktop") },
            { name: Translation.tr("What you changed"), what: String(root.changed), page: "about", note: Translation.tr("The family, and what you changed") },
            { name: Translation.tr("Arrange the desktop"), what: "", act: "editWidgets", note: Translation.tr("Carry them, size them, dress them, all on the desktop itself") }
        ]
    }
    function go(at: int): void { const line = root.lines[at]; if (line.act) root.host.act(line.act); else root.pageAsked(line.page) }
    readonly property int nameCols: root.lines.reduce((most, line) => Math.max(most, line.name.length), 0)

    Cover { width: parent.width; height: root.headRows * Tui.ch }
    TPicture {
        id: portrait
        visible: portrait.ready
        x: Tui.cw * 2
        y: Tui.ch
        width: root.faceCols * Tui.cw
        height: (root.headRows - 3) * Tui.ch
        source: Directories.avatarSourceAt(root.face)
        grain: 0.5
        // A face stays a face: shades and letters are too coarse for one this small.
        kind: ["shades", "letters"].includes(Tui.pictures) ? "halves" : Tui.pictures
        onFailedChanged: if (portrait.failed && root.face + 1 < Directories.userAvatarPaths.length) next.restart()
        Timer { id: next; interval: 0; onTriggered: root.face++ }
    }
    // Nobody left a picture: the letter they start with takes its place.
    TBig {
        visible: !portrait.ready && root.plain.length > 0
        x: portrait.x + Math.round((portrait.width - width) / 2)
        y: portrait.y + Math.round((portrait.height - height) / 2)
        text: root.plain.charAt(0)
        tone: Tui.line
        size: fit(portrait.width, portrait.height)
    }
    Column {
        x: root.nameCol * Tui.cw
        y: Tui.ch * (root.tall ? 2 : 1)
        width: parent.width - x - Tui.cw * 2
        TText { width: parent.width; label: true; say: DateTime.greeting; color: Tui.fg }
        Item { width: 1; height: Math.round(Tui.ch / 2); visible: root.tall }
        TBig {
            visible: root.built.length > 0
            text: root.built
            size: Math.min(root.tall ? 2 : 1, fit((root.cols - root.nameCol - 4) * Tui.cw, Tui.ch * 6))
        }
        TText { visible: root.built.length === 0; width: parent.width; say: root.name; font.bold: true; color: Tui.accent }
        Item { width: 1; height: Math.round(Tui.ch / 2) }
        TText { width: parent.width; say: root.today; color: Tui.soft }
        Item {
            visible: root.headRows > 7
            width: parent.width
            height: motd.height
            TText { say: "$"; color: Tui.accent; font.bold: true }
            TText {
                id: motd
                x: Tui.cw * 2
                width: parent.width - x - Tui.cw
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                say: root.message.slice(0, Math.round(root.message.length * root.written))
                color: Tui.fg
            }
            TCursor { visible: motd.lines === 1; x: motd.x + motd.contentWidth; y: Math.round((Tui.ch - height) / 2) }
        }
    }

    FamilyLine {
        id: families
        x: Tui.cw * 2
        y: root.headRows * Tui.ch
        width: root.width - x
    }
    TFrame {
        id: desk
        x: Tui.cw
        y: root.bodyRow * Tui.ch
        width: (root.wide ? Math.round((root.cols - 2) * 0.56) : root.cols - 1) * Tui.cw
        height: (root.room - root.yearRows) * Tui.ch
        focused: list.activeFocus
        title: Translation.tr("Your desktop")
        padX: 0
        TList {
            id: list
            anchors.fill: parent
            focus: true
            active: list.activeFocus
            activeFocusOnTab: true
            total: root.lines.length
            onUsed: index => root.go(index)
            Accessible.role: Accessible.List
            Accessible.name: Translation.tr("Your desktop")
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Right || event.key === Qt.Key_L) root.go(list.currentIndex)
                else if (!list.key(event)) return
                event.accepted = true
            }
            delegate: TRow {
                id: row
                readonly property var line: root.lines[row.index] ?? ({ name: "", what: "" })
                words: row.line.name
                label: true
                tone: Tui.soft
                end: ">"
                Accessible.name: [row.line.name, row.line.what].filter(Boolean).join(", ")
                // The sixteen inks it is all written with.
                Row {
                    visible: row.line.inks === true
                    y: Math.round(Tui.ch * 0.25)
                    Repeater { model: row.line.inks === true && desk.cols >= 56 ? 16 : 0; Rectangle { required property int index; width: Tui.cw; height: Math.round(Tui.ch / 2); color: Tui.sixteen[index] } }
                }
                TText {
                    parent: row
                    x: Tui.cw * (root.nameCols + 4)
                    width: Math.max(0, parent.width - x - Tui.cw * (row.line.inks === true && desk.cols >= 56 ? 21 : 4))
                    say: row.line.what
                }
            }
        }
    }
    ModuleHost {
        visible: root.wide
        x: desk.x + desk.width + Tui.gap * Tui.cw
        y: desk.y
        width: (root.cols * Tui.cw) - x
        height: desk.height
        module: root.wide ? "fetch" : ""
    }
    ModuleHost {
        id: year
        visible: root.dated
        x: Tui.cw
        y: desk.y + desk.height
        width: (root.cols - 1) * Tui.cw
        height: root.yearRows * Tui.ch
        module: root.dated ? "year" : ""
        focused: year.activeFocus
        activeFocusOnTab: true
        Accessible.role: Accessible.Pane
        Accessible.name: year.title
        Keys.onPressed: event => event.accepted = year.key(event)
        HoverHandler { id: dates }
    }
}
