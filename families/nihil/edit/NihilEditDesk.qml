pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.shared.background.edit
import qs.modules.shared.background.widgets
import qs.modules.nihil.style

// Arranging the desktop under NiHiL, one window per screen: a pill of glass comes down from the top (undo, redo, what
// just happened, the grid, every plate, every lock, Done) and the shelf of widgets rises from the bottom, while the
// desktop recedes into a card between them (DesktopEditStage) over NiHiL's own field. The window takes input only on
// the pill, the shelf, the chosen widget's keys and its sheet; the picture in hand is drawn across all of it.
Scope {
    id: scope

    // Where NiHiL's bar, dock and popups sit is part of the arranging: Undo and Cancel take it back with the widgets.
    Component.onCompleted: DesktopEditHistory.familyPaths = ["nihil.panel.position", "nihil.panel.style", "nihil.panel.visibility",
        "nihil.modules.dock", "nihil.dock.position", "nihil.dock.visibility", "nihil.notifications.position", "nihil.osd.position"]
    Component.onDestruction: DesktopEditHistory.familyPaths = []

    Variants {
        model: Quickshell.screens

        delegate: PanelWindow {
            id: desk

            required property var modelData
            screen: modelData
            readonly property string outputName: desk.screen?.name ?? ""
            readonly property bool present: GlobalStates.widgetEditMode
            property real p: 0
            readonly property bool shown: desk.p > 0.001

            visible: desk.shown || desk.present
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell:nihil-edit"
            // The keyboard is held a beat when the mode opens (Escape works at once), then taken on demand so the
            // widgets on the card keep the pointer.
            WlrLayershell.keyboardFocus: PolkitService.active || !desk.present ? WlrKeyboardFocus.None
                : desk.seeding ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
            anchors { top: true; bottom: true; left: true; right: true }

            BackgroundEffect.blurRegion: CompositorService.blurRegions && NihilStyle.blur && desk.shown ? glassZone : null
            Region {
                id: glassZone
                Region { item: head; radius: head.radius }
                Region { item: shelfGlass; radius: shelfGlass.radius }
            }
            mask: Region {
                item: head
                Region { item: shelfGlass }
                Region { item: sheetHit }
                Region { item: keysHit }
                Region { item: rightGripHit }
                Region { item: bottomGripHit }
            }
            component Hit: Item {
                property rect at: Qt.rect(0, 0, 0, 0)
                x: at.x
                y: at.y
                width: at.width
                height: at.height
            }
            Hit { id: keysHit; at: chosen.item?.keysRect ?? Qt.rect(0, 0, 0, 0) }
            Hit { id: rightGripHit; at: chosen.item?.rightGripRect ?? Qt.rect(0, 0, 0, 0) }
            Hit { id: bottomGripHit; at: chosen.item?.bottomGripRect ?? Qt.rect(0, 0, 0, 0) }

            property bool seeding: false
            Timer { id: seedTimer; interval: 350; onTriggered: desk.seeding = false }
            Behavior on p { NumberAnimation { duration: NihilStyle.durationLong; easing.type: Easing.OutCubic } }
            property bool entered: false
            Timer { id: enterTimer; interval: 0; onTriggered: desk.entered = true }
            Component.onCompleted: {
                enterTimer.start()
                DesktopEditStage.setHost(desk.outputName, true)
                if (desk.present)
                    desk.enter()
            }
            // Held until the desktop has made the card's parts, so the zoom, the pill and the shelf start together.
            Binding { target: desk; property: "p"; value: desk.entered && desk.present && DesktopEditStage.prepared(desk.outputName) ? 1 : 0 }
            onPresentChanged: if (desk.present) desk.enter()
            function enter(): void {
                desk.seeding = true
                seedTimer.restart()
                DesktopEditStage.look = (NihilStyle.dark ? "dark" : "light") + "-nihil"
                Quickshell.execDetached(["mkdir", "-p", DesktopEditStage.pictureDir])
                DesktopArrange.setBodies(desk.outputName, "bar", desk.barBodies)
            }
            // NiHiL's bar is a band along its edge, margin included; widgets keep clear of it. It follows the bar when
            // its edge changes here, by Undo or by Cancel.
            readonly property var barBodies: {
                const sw = desk.screen?.width ?? 0
                const sh = desk.screen?.height ?? 0
                const shows = (Config.options?.nihil?.panel?.visibility ?? "always") !== "hidden"
                const t = NihilStyle.barSpace
                const band = ({ top: [0, 0, sw, t], bottom: [0, sh - t, sw, t], left: [0, 0, t, sh], right: [sw - t, 0, t, sh] })[NihilStyle.barEdge]
                return shows && sw > 0 && band
                    ? [{ id: "bar", name: Translation.tr("Bar"), x: band[0], y: band[1], w: band[2], h: band[3], radius: 0 }] : []
            }
            onBarBodiesChanged: if (desk.present) DesktopArrange.setBodies(desk.outputName, "bar", desk.barBodies)

            // ── The card between the pill and the shelf; windows step aside ──
            readonly property real margin: NihilStyle.screenMargin
            readonly property var stageNow: [desk.outputName, Math.max(0, Math.min(1, desk.p)),
                desk.margin + head.height, desk.margin + shelfGlass.height]
            onStageNowChanged: DesktopEditStage.setStage(desk.stageNow[0], desk.stageNow[1], desk.stageNow[2], desk.stageNow[3])
            readonly property bool parks: desk.present && (GlobalStates.focusedScreen?.name ?? desk.outputName) === desk.outputName
            onParksChanged: if (desk.parks) DesktopEditStage.park(desk.outputName)
            readonly property bool settledHome: !desk.present && desk.p < 0.04
            onSettledHomeChanged: if (desk.settledHome) DesktopEditStage.unpark()
            Component.onDestruction: {
                DesktopArrange.setBodies(desk.outputName, "bar", [])
                DesktopEditStage.setStage(desk.outputName, 0, 0, 0)
                DesktopEditStage.setHost(desk.outputName, false)
                if (!desk.present)
                    DesktopEditStage.unpark()
            }

            // ── Keys: Escape steps back (search, choice, the mode), Ctrl+Z/Y, Ctrl+F, the arrows nudge ──
            readonly property bool holdsKeyboard: desk.present && (GlobalStates.focusedScreen?.name ?? desk.outputName) === desk.outputName
            readonly property bool selecting: GlobalStates.selectedDesktopWidget.length > 0
            Shortcut { sequence: "Ctrl+F"; enabled: desk.holdsKeyboard && !shelf.searching; onActivated: shelf.openSearch() }
            Shortcut {
                sequence: "Escape"
                enabled: desk.holdsKeyboard
                onActivated: {
                    if (shelf.searching) shelf.escapeSearch()
                    else if (desk.selecting) GlobalStates.clearDesktopWidgetSelection()
                    else GlobalStates.setWidgetEditMode(false)
                }
            }
            Shortcut { sequences: [StandardKey.Undo]; enabled: desk.holdsKeyboard && !shelf.searching; onActivated: DesktopEditHistory.undo() }
            Shortcut { sequences: [StandardKey.Redo, "Ctrl+Y"]; enabled: desk.holdsKeyboard && !shelf.searching; onActivated: DesktopEditHistory.redo() }
            readonly property bool nudging: desk.holdsKeyboard && desk.selecting && !shelf.searching
            Shortcut { sequence: "Left"; enabled: desk.nudging; onActivated: GlobalStates.desktopWidgetNudge(-1, 0) }
            Shortcut { sequence: "Right"; enabled: desk.nudging; onActivated: GlobalStates.desktopWidgetNudge(1, 0) }
            Shortcut { sequence: "Up"; enabled: desk.nudging; onActivated: GlobalStates.desktopWidgetNudge(0, -1) }
            Shortcut { sequence: "Down"; enabled: desk.nudging; onActivated: GlobalStates.desktopWidgetNudge(0, 1) }
            Shortcut { sequence: "Shift+Left"; enabled: desk.nudging; onActivated: GlobalStates.desktopWidgetNudge(-10, 0) }
            Shortcut { sequence: "Shift+Right"; enabled: desk.nudging; onActivated: GlobalStates.desktopWidgetNudge(10, 0) }
            Shortcut { sequence: "Shift+Up"; enabled: desk.nudging; onActivated: GlobalStates.desktopWidgetNudge(0, -10) }
            Shortcut { sequence: "Shift+Down"; enabled: desk.nudging; onActivated: GlobalStates.desktopWidgetNudge(0, 10) }

            // A switch for every widget at once: lit while any widget still has it, one press sets it on all.
            component EveryKey: NButton {
                id: every
                required property string option
                property string onGlyph
                property string offGlyph
                property string onName
                property string offName
                readonly property string shared: DesktopWidgetOptions.everyState(every.option)
                readonly property bool on: every.shared === "true" || (every.option !== "locked" && every.shared !== "false")
                visible: every.shared !== ""
                icon: every.on ? every.onGlyph : every.offGlyph
                tone: "transparent"
                highlighted: every.on
                Accessible.name: every.on ? every.onName : every.offName
                onClicked: DesktopWidgetOptions.setEvery(every.option, !every.on)
            }

            // ── The pill ──
            NGlass {
                id: head
                readonly property bool gridOn: Config.options?.background?.widgets?.editGrid?.snap ?? true
                anchors.horizontalCenter: parent.horizontalCenter
                y: desk.margin - (head.height + desk.margin + NihilStyle.s(12)) * (1 - desk.p)
                width: headRow.implicitWidth + NihilStyle.s(14)
                height: NihilStyle.s(50)
                radius: height / 2
                opacity: Math.min(1, desk.p * 1.4)
                activeGlow: desk.present ? 0.35 : 0

                MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

                Row {
                    id: headRow
                    anchors.centerIn: parent
                    spacing: NihilStyle.s(2)

                    NButton {
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "undo"
                        tone: "transparent"
                        enabled: DesktopEditHistory.undoStack.length > 0
                        opacity: enabled ? 1 : 0.35
                        Accessible.name: Translation.tr("Undo")
                        onClicked: DesktopEditHistory.undo()
                    }
                    NButton {
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "redo"
                        tone: "transparent"
                        enabled: DesktopEditHistory.redoStack.length > 0
                        opacity: enabled ? 1 : 0.35
                        Accessible.name: Translation.tr("Redo")
                        onClicked: DesktopEditHistory.redo()
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(title.implicitWidth, hint.implicitWidth) + NihilStyle.s(28)
                        NText {
                            id: title
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: DesktopEditHistory.notice.length > 0 ? DesktopEditHistory.notice : Translation.tr("Edit desktop")
                            font.pixelSize: NihilStyle.textBody
                            font.weight: Font.DemiBold
                        }
                        NText {
                            id: hint
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: Translation.tr("Drag to place · click to use")
                            color: NihilStyle.textSecondary
                            font.pixelSize: NihilStyle.textCaption
                        }
                    }
                    NButton {
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "grid"
                        tone: "transparent"
                        highlighted: head.gridOn
                        Accessible.name: head.gridOn ? Translation.tr("Snap to grid: on") : Translation.tr("Snap to grid: off")
                        onClicked: Config.setNestedValue("background.widgets.editGrid.snap", !head.gridOn)
                    }
                    EveryKey {
                        anchors.verticalCenter: parent.verticalCenter
                        option: "showBackground"
                        onGlyph: "layers"
                        offGlyph: "layers"
                        onName: Translation.tr("Hide every background")
                        offName: Translation.tr("Show every background")
                    }
                    EveryKey {
                        anchors.verticalCenter: parent.verticalCenter
                        option: "locked"
                        onGlyph: "lock"
                        offGlyph: "lock_open"
                        onName: Translation.tr("Unlock every widget")
                        offName: Translation.tr("Lock every widget")
                    }
                    Item { width: NihilStyle.s(4); height: 1 }
                    // Leaves with the desktop as it was when the mode opened; quiet until something changed.
                    NButton {
                        anchors.verticalCenter: parent.verticalCenter
                        label: Translation.tr("Cancel")
                        enabled: DesktopEditHistory.changed
                        opacity: enabled ? 1 : 0.35
                        radius: height / 2
                        onClicked: DesktopEditHistory.cancel()
                    }
                    NButton {
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "check"
                        label: Translation.tr("Done")
                        highlighted: true
                        radius: height / 2
                        onClicked: GlobalStates.setWidgetEditMode(false)
                    }
                }
            }

            // ── The shelf ──
            NGlass {
                id: shelfGlass
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(NihilStyle.s(1640), desk.width - NihilStyle.s(96))
                height: shelf.fullHeight
                y: desk.height - desk.margin - shelfGlass.height + (shelfGlass.height + desk.margin + NihilStyle.s(12)) * (1 - desk.p)
                radius: NihilStyle.radiusPanel
                opacity: Math.min(1, desk.p * 1.4)

                WidgetShelf {
                    id: shelf
                    anchors.fill: parent
                    outputName: desk.outputName
                    ghostLayer: ghostLayer
                    enabled: desk.present
                    face: shelfFace
                    pages: shelfFace.pages
                    Component.onCompleted: shelfFace.shelf = shelf
                    entries: {
                        const list = DesktopWidgetRegistry.entriesFor(Plugins.active).map(entry => entry.key).map(key => shelfFace.prepare({
                            key: key, glyph: DesktopWidgetRegistry.glyph(key), name: shelfFace.nameOf(key), english: shelfFace.nameOf(key),
                            tint: DesktopWidgetRegistry.tint(key), category: DesktopWidgetRegistry.categoryOf(key),
                            words: [key, DesktopWidgetRegistry.keywordsOf(key), shelf.categoryNames[DesktopWidgetRegistry.categoryOf(key)] ?? "",
                                DesktopWidgetRegistry.categoryOf(key)].join(" ") }))
                        for (const custom of (CustomWidgets.ready ? CustomWidgets.widgets : []))
                            list.push(shelfFace.prepare({ key: "custom." + custom.id, glyph: custom.icon || "widgets", name: custom.name,
                                english: custom.name, tint: DesktopWidgetRegistry.customTint, words: DesktopWidgetRegistry.customWords(custom),
                                category: DesktopWidgetRegistry.customCategory(custom) }))
                        return list
                    }
                }
            }

            // ── The chosen widget's keys and the name of the one under the pointer, over the card at true size ──
            readonly property var card: DesktopEditStage.cardFor(desk.outputName, desk.width, desk.height)
            component Outfit: Loader {
                id: outfit
                property var entry: null
                readonly property Item widget: outfit.entry?.output === desk.outputName ? outfit.entry.widget : null
                active: outfit.widget !== null
                x: desk.card.x + (outfit.widget?.x ?? 0) * desk.card.s
                y: desk.card.y + (outfit.widget?.y ?? 0) * desk.card.s
                width: (outfit.widget?.width ?? 0) * desk.card.s
                height: (outfit.widget?.height ?? 0) * desk.card.s
                sourceComponent: NihilWidgetOutfit {
                    overlay: true
                    widget: outfit.widget
                    width: outfit.width
                    height: outfit.height
                    room: Qt.rect(0, head.y + head.height, desk.width, shelfGlass.y - head.y - head.height)
                }
            }
            Outfit {
                entry: DesktopEditStage.pointed?.widget !== DesktopEditStage.chosen?.widget ? DesktopEditStage.pointed : null
            }
            Outfit {
                id: chosen
                entry: DesktopEditStage.chosen
            }

            NihilWidgetSheet {
                id: sheet
                anchors.fill: parent
                outputName: desk.outputName
                card: desk.card
                avoidTop: Qt.rect(head.x, head.y, head.width, head.height)
                avoidBottom: Qt.rect(shelfGlass.x, shelfGlass.y, shelfGlass.width, shelfGlass.height)
            }
            Item {
                id: sheetHit
                x: sheet.hitRect.x
                y: sheet.hitRect.y
                width: sheet.hitRect.width
                height: sheet.hitRect.height
            }

            Item { id: ghostLayer; anchors.fill: parent; z: 50 }

            NihilShelfFace { id: shelfFace }
        }
    }
}
