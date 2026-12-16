pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.shared.background.widgets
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

    function goTo(target: var): void {
        const idx = parseInt(target)
        const found = !isNaN(idx) ? Options.pages[idx] : Options.pages.find(p => p.id === String(target))
        if (!found) return
        root.query = ""
        searchBox.text = ""
        root.pageId = found.id
        flick.contentY = 0
    }

    function act(name: string): void {
        if (name === "applyWidgetVariant") {
            const v = String(ArawatoConfig.getValue("widgets.variant", "tui"))
            DesktopWidgetDesign.apply(v === "instrument" ? "instrument" : v === "readout" ? "readout" : "individual")
            root.statusBanner = Translation.tr("WIDGET VARIANT SYNCED")
        } else if (name === "openEditWidgets") {
            root.closeRequested()
            GlobalStates.setWidgetEditMode(true)
            GlobalStates.widgetSearchOpen = true
            return
        } else if (name === "resetWidgets") {
            ArawatoConfig.resetWidgetLayouts()
            root.statusBanner = Translation.tr("WIDGET LAYOUT RESET")
        } else if (name === "clearNotes") {
            ArawatoConfig.setValue("notes.items", [])
            root.statusBanner = Translation.tr("NOTES CLEARED")
        } else if (name === "openWallpapers") {
            root.closeRequested()
            GlobalStates.wallpaperSelectorOpen = true
            return
        } else if (name === "openHub") {
            root.goTo("hub")
            root.statusBanner = Translation.tr("OPENING HUB")
        } else if (name === "openCheatsheet") {
            root.closeRequested()
            GlobalStates.cheatsheetOpen = true
            return
        } else if (name === "reloadShell") {
            Quickshell.execDetached([Directories.inir, "restart"])
            root.statusBanner = Translation.tr("RELOADING SHELL")
        } else if (name === "restoreAll") {
            const batch = {}
            const rows = Options.allRows()
            for (let i = 0; i < rows.length; i++) {
                const r = rows[i]
                if (!r.base && r.type !== "action" && r.key) {
                    const defVal = root.factory(r.key)
                    if (defVal !== undefined) batch[r.key] = defVal
                }
            }
            ArawatoConfig.setValues(batch)
            root.statusBanner = Translation.tr("DEFAULTS RESTORED")
        }
        bannerTimer.restart()
    }

    readonly property var displayedSections: {
        const q = root.query.trim().toLowerCase()
        if (q.length === 0) return root.currentPage.sections ?? []
        const words = q.split(" ").filter(Boolean)
        const matches = Options.allRows().filter(r => {
            const hay = [r.label, r.note, r.key, r.pageTitle, r.sectionTitle].join(" ").toLowerCase()
            return words.every(w => hay.includes(w))
        })
        return [{ title: Translation.tr("SEARCH RESULTS") + " (" + matches.length + ")", rows: matches }]
    }

    Timer { id: bannerTimer; interval: 2600; onTriggered: root.statusBanner = "" }
    onVisibleChanged: if (!visible) bannerTimer.stop()
    Shortcut { sequence: "Ctrl+F"; enabled: root.visible; onActivated: searchBox.forceActiveFocus() }
    Keys.onEscapePressed: event => {
        if (root.query.length > 0) { root.query = ""; searchBox.text = "" }
        else { root.closeRequested() }
        event.accepted = true
    }

    Rectangle {
        anchors.fill: parent
        color: ArawatoStyle.carbon
        border.width: 1
        border.color: ArawatoStyle.crimson
        Rectangle {
            visible: ArawatoStyle.doubleBorder
            anchors.fill: parent; anchors.margins: 3
            color: "transparent"; border.width: 1; border.color: ArawatoStyle.dim
        }
    }

    MouseArea { anchors.fill: parent }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 10

        Rectangle {
            Layout.preferredWidth: 210
            Layout.fillHeight: true
            color: ArawatoStyle.graphite
            border.width: 1
            border.color: ArawatoStyle.dim

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 8
                spacing: 7

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 28
                    color: ArawatoStyle.carbon
                    border.width: 1
                    border.color: ArawatoStyle.crimson
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                        Text { Layout.fillWidth: true; text: "SYS.CFG // aRaWaTo"; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true; color: ArawatoStyle.bone }
                        Rectangle { width: 7; height: 7; color: ArawatoStyle.crimson }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 26
                    color: ArawatoStyle.carbon
                    border.width: 1
                    border.color: searchBox.activeFocus ? ArawatoStyle.crimson : ArawatoStyle.dim
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 6; spacing: 4
                        Text { text: "/"; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textUi; color: ArawatoStyle.crimson; font.bold: true }
                        TextInput {
                            id: searchBox; Layout.fillWidth: true
                            font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; color: ArawatoStyle.bone; selectByMouse: true
                            onTextChanged: root.query = text
                            Text { visible: !searchBox.text && !searchBox.activeFocus; anchors.verticalCenter: parent.verticalCenter; text: Translation.tr("SEARCH [CTRL+F]"); font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; color: ArawatoStyle.mute }
                        }
                    }
                }

                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 3
                    model: Options.pages
                    delegate: Rectangle {
                        id: navItem
                        required property var modelData
                        required property int index
                        readonly property bool active: root.query.length === 0 && root.pageId === modelData.id
                        width: ListView.view.width
                        height: 26
                        color: active ? ArawatoStyle.crimson : (navMa.containsMouse ? ArawatoStyle.graphiteHover : ArawatoStyle.carbon)
                        border.width: 1
                        border.color: active ? ArawatoStyle.crimson : ArawatoStyle.dim
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 7; anchors.rightMargin: 7; spacing: 6
                            Text { text: navItem.modelData.code; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro; font.bold: true; color: navItem.active ? ArawatoStyle.inkOnAccent : ArawatoStyle.crimson }
                            Text { Layout.fillWidth: true; text: navItem.modelData.tag; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: navItem.active; color: navItem.active ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone }
                        }
                        MouseArea { id: navMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.goTo(navItem.modelData.id) }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 34
                    color: ArawatoStyle.carbon
                    border.width: 1
                    border.color: ArawatoStyle.dim
                    ColumnLayout {
                        anchors.fill: parent; anchors.margins: 5; spacing: 1
                        Text { text: "COMP: " + String(CompositorService.compositor || "wayland").toUpperCase() + " · " + Quickshell.screens.length + " OUT"; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro; color: ArawatoStyle.mute }
                        Text { text: "LOWPWR: " + (ArawatoStyle.lowPower ? "ON" : "OFF") + " · " + ArawatoStyle.panelStyle.toUpperCase(); font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro; color: ArawatoStyle.crimson }
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 8

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 46
                color: ArawatoStyle.graphite
                border.width: 1
                border.color: root.statusBanner.length > 0 ? ArawatoStyle.ok : ArawatoStyle.crimsonDim
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 10; spacing: 8
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 1
                        Text { text: root.query.length > 0 ? "FILTER :: " + root.query.toUpperCase() : "[" + root.currentPage.code + "] " + Translation.tr(root.currentPage.title).toUpperCase(); font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textTitle; font.bold: true; color: ArawatoStyle.bone }
                        Text { Layout.fillWidth: true; text: root.statusBanner.length > 0 ? "STATUS // " + root.statusBanner : Translation.tr(root.currentPage.summary ?? ""); font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; color: root.statusBanner.length > 0 ? ArawatoStyle.ok : ArawatoStyle.mute; elide: Text.ElideRight }
                    }
                    Rectangle {
                        implicitWidth: closeLbl.implicitWidth + 16; implicitHeight: 24
                        color: closeMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.carbon
                        border.width: 1; border.color: ArawatoStyle.crimson
                        Text { id: closeLbl; anchors.centerIn: parent; text: Translation.tr("[ESC // EXIT]"); font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true; color: closeMa.containsMouse ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone }
                        MouseArea { id: closeMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.closeRequested() }
                    }
                }
            }

            Loader {
                id: hubLoader
                visible: root.query.length === 0 && Boolean(root.currentPage.hubView)
                active: visible
                Layout.fillWidth: true
                Layout.fillHeight: true
                sourceComponent: ArawatoHubPage {}
            }

            Loader {
                id: compLoader
                visible: root.query.length === 0 && Boolean(root.currentPage.compositorView)
                active: visible
                Layout.fillWidth: true
                Layout.fillHeight: true
                sourceComponent: ArawatoCompositorPage {
                    onCloseRequested: root.closeRequested()
                }
            }

            Flickable {
                id: flick
                visible: !hubLoader.visible && !compLoader.visible
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: width
                contentHeight: sectionsCol.implicitHeight + 12

                ColumnLayout {
                    id: sectionsCol
                    width: flick.width
                    spacing: 10

                    ArawatoBarPreview {
                        visible: root.query.length === 0 && Boolean(root.currentPage.preview)
                    }

                    Repeater {
                        model: root.displayedSections
                        delegate: ColumnLayout {
                            id: secBlock
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: 5
                            RowLayout {
                                spacing: 6
                                Rectangle { width: 7; height: 7; color: ArawatoStyle.crimson }
                                Text { text: "┤ " + Translation.tr(secBlock.modelData.title ?? "").toUpperCase() + " ├"; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true; color: ArawatoStyle.crimson }
                            }
                            Repeater {
                                model: secBlock.modelData.rows ?? []
                                delegate: ArawatoSettingRow { required property var modelData; option: modelData; host: root }
                            }
                        }
                    }
                }
            }
        }
    }
}
