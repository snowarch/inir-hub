pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.arawato.style
import ".."
import "ArawatoOptions.js" as Options
Item {
    id: root
    property bool windowed: true
    property string pageId: "look"
    property string query: ""
    property string statusBanner: ""
    readonly property int pageIndex: Math.max(0, Options.pages.findIndex(p => p.id === root.pageId))
    readonly property var currentPage: Options.pages[root.pageIndex] ?? Options.pages[0]
    signal closeRequested()
    ArawatoConfigSchema { id: factoryValues }
    function plain(v: var): var { return v !== null && typeof v === "object" && v.length !== undefined ? Array.from(v) : v }
    function factory(dotPath: string): var { return root.plain(dotPath.split(".").reduce((node, part) => node?.[part], factoryValues)) }
    function goTo(target: var): void { const idx = parseInt(target); const found = !isNaN(idx) ? Options.pages[idx] : Options.pages.find(p => p.id === String(target)); if (!found) return; root.query = ""; searchBox.text = ""; root.pageId = found.id; flick.contentY = 0 }
    function act(name: string): void {
        if (name === "resetWidgets") { Config.setNestedValues({ "arawato.widgets.x": -1, "arawato.widgets.y": -1, "arawato.widgets.clockX": -1, "arawato.widgets.clockY": -1, "arawato.widgets.weatherX": -1, "arawato.widgets.weatherY": -1, "arawato.widgets.mediaX": -1, "arawato.widgets.mediaY": -1, "arawato.widgets.height": 0, "arawato.widgets.clockH": 0, "arawato.widgets.weatherH": 0, "arawato.widgets.mediaH": 0, "arawato.widgets.clockW": 230, "arawato.widgets.weatherW": 230, "arawato.widgets.mediaW": 468, "arawato.widgets.width": 460 }); root.statusBanner = Translation.tr("WIDGET LAYOUT RESET") }
        else if (name === "clearNotes") { Config.setNestedValue("arawato.notes.items", []); root.statusBanner = Translation.tr("NOTES CLEARED") }
        else if (name === "openWallpapers") { Quickshell.execDetached([Quickshell.shellPath("scripts/inir"), "wallpaperSelector", "open"]) }
        else if (name === "restoreAll") { const batch = {}; const rows = Options.allRows(); for (let i = 0; i < rows.length; i++) { const r = rows[i]; if (!r.base && r.type !== "action" && r.key) { const defVal = root.factory(r.key); if (defVal !== undefined) batch["arawato." + r.key] = defVal } } Config.setNestedValues(batch); root.statusBanner = Translation.tr("ROLLBACK COMPLETE") }
        bannerTimer.restart()
    }
    readonly property var displayedSections: {
        const q = root.query.trim().toLowerCase()
        if (q.length === 0) return root.currentPage.sections ?? []
        const words = q.split(" ").filter(Boolean)
        const matches = Options.allRows().filter(r => { const hay = [r.label, r.note, r.key, r.pageTitle, r.sectionTitle].join(" ").toLowerCase(); return words.every(w => hay.includes(w)) })
        return [{ title: Translation.tr("SEARCH INDEX") + " (" + matches.length + ")", rows: matches }]
    }
    Timer { id: bannerTimer; interval: 2600; onTriggered: root.statusBanner = "" }
    Shortcut { sequence: "Ctrl+F"; enabled: root.visible; onActivated: searchBox.forceActiveFocus() }
    Keys.onEscapePressed: event => { if (root.query.length > 0) { root.query = ""; searchBox.text = "" } else { root.closeRequested() } event.accepted = true }
    HudFrame { anchors.fill: parent; cut: 10; fillColor: ArawatoStyle.hudBg; borderColor: ArawatoStyle.hudSand; borderWidth: 1; doubleLine: true; innerBorderColor: ArawatoStyle.hudLine }
    MouseArea { anchors.fill: parent }
    RowLayout {
        anchors.fill: parent; anchors.margins: 12; spacing: 10
        Rectangle {
            Layout.preferredWidth: 214; Layout.fillHeight: true; color: ArawatoStyle.hudPanel; border.width: 1; border.color: ArawatoStyle.hudLine
            ColumnLayout {
                anchors.fill: parent; anchors.margins: 8; spacing: 8
                Item {
                    Layout.fillWidth: true; implicitHeight: 28
                    HudFrame { anchors.fill: parent; cut: 5; fillColor: ArawatoStyle.hudBg; borderColor: ArawatoStyle.hudSand }
                    RowLayout { anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; Text { text: "SYS.CFG // aRaWaTo"; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true; color: ArawatoStyle.hudSandBright } Rectangle { width: 7; height: 7; color: ArawatoStyle.crimson } }
                }
                Rectangle {
                    Layout.fillWidth: true; implicitHeight: 28; color: ArawatoStyle.hudOnAccent; border.width: 1; border.color: searchBox.activeFocus ? ArawatoStyle.hudSandBright : ArawatoStyle.hudLine
                    RowLayout {
                        anchors.fill: parent; anchors.margins: 5; spacing: 4
                        Text { text: "/"; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textUi; color: ArawatoStyle.hudSand }
                        TextInput { id: searchBox; Layout.fillWidth: true; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; color: ArawatoStyle.hudSandBright; selectByMouse: true; onTextChanged: root.query = text; Text { visible: !searchBox.text && !searchBox.activeFocus; text: Translation.tr("QUERY [CTRL+F]"); font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; color: ArawatoStyle.hudMute } }
                    }
                }
                ListView {
                    Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 4; model: Options.pages
                    delegate: Rectangle {
                        id: navItem; required property var modelData; required property int index; readonly property bool active: root.query.length === 0 && root.pageId === modelData.id
                        width: ListView.view.width; height: 28; color: active ? ArawatoStyle.hudSand : navMa.containsMouse ? ArawatoStyle.hudCardHover : ArawatoStyle.hudBg; border.width: 1; border.color: active ? ArawatoStyle.hudSandBright : ArawatoStyle.hudLine
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; spacing: 6
                            Text { text: navItem.modelData.code; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro; font.bold: true; color: navItem.active ? ArawatoStyle.crimson : ArawatoStyle.hudMute }
                            Text { Layout.fillWidth: true; text: navItem.modelData.tag; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: navItem.active; color: navItem.active ? ArawatoStyle.hudOnAccent : ArawatoStyle.hudSand }
                        }
                        MouseArea { id: navMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.goTo(navItem.modelData.id) }
                    }
                }
                Row {
                    Layout.alignment: Qt.AlignHCenter; spacing: 2
                    Repeater {
                        model: 20
                        delegate: Column { required property int index; spacing: 2; Rectangle { width: 6; height: 4; color: index % 2 === 0 ? ArawatoStyle.hudSand : "transparent" } Rectangle { width: 6; height: 4; color: index % 2 === 1 ? ArawatoStyle.hudSand : "transparent" } }
                    }
                }
            }
        }
        ColumnLayout {
            Layout.fillWidth: true; Layout.fillHeight: true; spacing: 8
            Item {
                Layout.fillWidth: true; implicitHeight: 48
                HudFrame { anchors.fill: parent; cut: 7; fillColor: ArawatoStyle.hudPanel; borderColor: root.statusBanner.length > 0 ? ArawatoStyle.hudSandBright : ArawatoStyle.hudLine; doubleLine: true; innerBorderColor: ArawatoStyle.hudLine }
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 12; spacing: 8
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 1
                        Text { text: root.query.length > 0 ? "FILTER :: " + root.query.toUpperCase() : "[" + root.currentPage.code + "] " + Translation.tr(root.currentPage.title).toUpperCase(); font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textTitle; font.bold: true; color: ArawatoStyle.hudSandBright }
                        Text { text: root.statusBanner.length > 0 ? "STATUS // " + root.statusBanner : Translation.tr(root.currentPage.summary ?? ""); font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; color: root.statusBanner.length > 0 ? ArawatoStyle.ok : ArawatoStyle.hudMute; elide: Text.ElideRight; Layout.fillWidth: true }
                    }
                    Item {
                        implicitWidth: closeLbl.implicitWidth + 18; implicitHeight: 26
                        HudFrame { anchors.fill: parent; cut: 5; fillColor: closeMa.containsMouse ? ArawatoStyle.hudSand : ArawatoStyle.hudOnAccent; borderColor: ArawatoStyle.hudSand }
                        Text { id: closeLbl; anchors.centerIn: parent; text: Translation.tr("ESC // EXIT"); font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true; color: closeMa.containsMouse ? ArawatoStyle.hudOnAccent : ArawatoStyle.hudSandBright }
                        MouseArea { id: closeMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.closeRequested() }
                    }
                }
            }
            Flickable {
                id: flick; Layout.fillWidth: true; Layout.fillHeight: true; clip: true; contentWidth: width; contentHeight: sectionsCol.implicitHeight + 12
                ColumnLayout {
                    id: sectionsCol; width: flick.width; spacing: 12
                    Repeater {
                        model: root.displayedSections
                        delegate: ColumnLayout {
                            id: secBlock; required property var modelData; Layout.fillWidth: true; spacing: 6
                            RowLayout { spacing: 6; Rectangle { width: 8; height: 8; color: ArawatoStyle.hudSand } Text { text: Translation.tr(secBlock.modelData.title ?? "").toUpperCase(); font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true; color: ArawatoStyle.hudSand } }
                            Repeater { model: secBlock.modelData.rows ?? []; delegate: ArawatoSettingRow { required property var modelData; option: modelData; host: root } }
                        }
                    }
                }
            }
        }
    }
}

