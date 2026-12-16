pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.arawato.style

PanelWindow {
    id: win

    readonly property var targetScreen: {
        const name = GlobalStates.wallpaperSelectorTargetMonitor ?? ""
        return (name.length > 0 ? Quickshell.screens.find(s => s.name === name) : null) ?? GlobalStates.focusedScreen ?? Quickshell.screens[0]
    }
    readonly property string monitorName: {
        if (!(Config.options?.background?.multiMonitor?.enable ?? false)) return ""
        const gsTarget = GlobalStates.wallpaperSelectorTargetMonitor ?? ""
        return gsTarget.length > 0 ? gsTarget : (targetScreen?.name ?? "")
    }

    screen: targetScreen
    readonly property bool selectorOpen: GlobalStates.wallpaperSelectorOpen
        || GlobalStates.coverflowSelectorOpen
        || GlobalStates.wallpaperLauncherOpen

    property real reveal: 0.0
    NumberAnimation {
        id: openAnim
        target: win
        property: "reveal"
        from: 0.0
        to: 1.0
        duration: ArawatoStyle.panelTransitionDuration
        easing.type: Easing.OutCubic
    }
    function _syncReveal(): void {
        openAnim.stop()
        if (!win.selectorOpen) {
            win.reveal = 0.0
            return
        }
        if (ArawatoStyle.panelTransitionsEnabled) {
            win.reveal = 0.0
            openAnim.start()
        } else {
            win.reveal = 1.0
        }
        keyScope.forceActiveFocus()
    }

    visible: win.selectorOpen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell:arawato-wallpaper-selector"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: (win.selectorOpen && !PolkitService.active) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors { top: true; bottom: true; left: true; right: true }

    ArawatoWallpaperController {
        id: ctrl
        active: win.selectorOpen
        screen: win.targetScreen
        monitorName: win.monitorName
        onClosed: {
            GlobalStates.wallpaperSelectorOpen = false
            GlobalStates.coverflowSelectorOpen = false
            GlobalStates.wallpaperLauncherOpen = false
        }
    }

    onSelectorOpenChanged: win._syncReveal()
    Component.onCompleted: win._syncReveal()

    component TuiChip: Rectangle {
        id: chip
        property string label: ""
        property bool active: false
        property bool accentBorder: false
        signal clicked()

        implicitWidth: cTxt.implicitWidth + 12
        implicitHeight: 22
        color: cMa.containsMouse ? ArawatoStyle.crimson : (chip.active ? ArawatoStyle.graphiteActive : ArawatoStyle.carbon)
        border.width: 1
        border.color: (chip.active || chip.accentBorder || cMa.containsMouse) ? ArawatoStyle.crimson : ArawatoStyle.dim

        Text {
            id: cTxt
            anchors.centerIn: parent
            text: chip.label
            color: cMa.containsMouse ? ArawatoStyle.inkOnAccent : (chip.active ? ArawatoStyle.bone : ArawatoStyle.mute)
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textSmall
            font.bold: chip.active
        }

        MouseArea { id: cMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: chip.clicked() }
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0.04, 0.04, 0.04, 0.20 * win.reveal) // literal: subtle modal scrim so live wallpaper preview remains clearly visible
        MouseArea { anchors.fill: parent; enabled: win.selectorOpen; onClicked: ctrl.close() }
    }

    Rectangle {
        id: keyScope
        focus: true
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: ArawatoStyle.barHeight + ArawatoStyle.barMargin * 2 + 10
        width: Math.min(820, win.width - 36)
        height: Math.min(340, win.height - 110)
        color: ArawatoStyle.panelSurface
        border.width: 1
        border.color: ArawatoStyle.crimson
        opacity: win.reveal
        transform: Translate {
            y: (1.0 - win.reveal) * 8
        }

        Rectangle { visible: ArawatoStyle.glowEnabled; anchors.fill: parent; anchors.margins: -2; color: "transparent"; border.width: 2; border.color: ArawatoStyle.neonGlow }
        MouseArea { anchors.fill: parent }

        Keys.onPressed: event => {
            const ctrlAltT = (event.modifiers & Qt.ControlModifier) && (event.modifiers & Qt.AltModifier) && event.key === Qt.Key_T
            if (event.key === Qt.Key_Escape || ctrlAltT) { ctrl.close(); event.accepted = true }
            else if (event.key === Qt.Key_Left) { ctrl.move(-1); event.accepted = true }
            else if (event.key === Qt.Key_Right) { ctrl.move(1); event.accepted = true }
            else if (event.key === Qt.Key_Up) { ctrl.move(ctrl.viewMode === "grid" ? -4 : -1); event.accepted = true }
            else if (event.key === Qt.Key_Down) { ctrl.move(ctrl.viewMode === "grid" ? 4 : 1); event.accepted = true }
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { ctrl.applyEntry(ctrl.selected, ctrl.applyTarget); event.accepted = true }
            else if (event.key === Qt.Key_Tab) { ctrl.cycleApplyTarget(); event.accepted = true }
        }

        Rectangle {
            anchors.top: parent.top; anchors.topMargin: -9; anchors.left: parent.left; anchors.leftMargin: 12
            width: hdrTxt.implicitWidth + 10; height: 18; color: ArawatoStyle.carbon
            Text {
                id: hdrTxt
                anchors.centerIn: parent
                text: "┤ " + Translation.tr("WALLPAPER PICKER") + " // " + (ctrl.sourceTab === "library" ? ctrl.folderName : ctrl.sourceTab.toUpperCase()) + " ├"
                color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall
            }
        }

        ColumnLayout {
            anchors.fill: parent; anchors.margins: 10; anchors.topMargin: 14; spacing: 6

            // Row 1: Source tabs + explicit apply actions
            RowLayout {
                Layout.fillWidth: true; spacing: 4
                TuiChip { label: Translation.tr("BIBLIOTECA"); active: ctrl.sourceTab === "library"; onClicked: ctrl.setSource("library") }
                TuiChip { label: "★ " + Translation.tr("FAVORITOS"); active: ctrl.sourceTab === "favorites"; onClicked: ctrl.setSource("favorites") }
                TuiChip { visible: ctrl.onlineEnabled; label: "WALLHAVEN"; active: ctrl.sourceTab === "wallhaven"; onClicked: ctrl.setSource("wallhaven") }
                TuiChip { visible: ctrl.onlineEnabled; label: "▶ " + Translation.tr("EN VIVO MP4"); active: ctrl.sourceTab === "live"; onClicked: ctrl.setSource("live") }

                Item { Layout.fillWidth: true }

                TuiChip {
                    label: ctrl.isFavorite(ctrl.selected) ? "★" : "☆"
                    active: ctrl.isFavorite(ctrl.selected)
                    onClicked: ctrl.toggleFavorite(ctrl.selected)
                }
                TuiChip {
                    label: Translation.tr("ESCRITORIO")
                    active: ctrl.applyTarget === "main"
                    onClicked: ctrl.applyEntry(ctrl.selected, "main")
                }
                TuiChip {
                    label: Translation.tr("VISTA GRAL")
                    active: ctrl.applyTarget === "backdrop"
                    onClicked: ctrl.applyEntry(ctrl.selected, "backdrop")
                }
                TuiChip {
                    label: ctrl.downloadingKey.length > 0
                        ? ("DL " + Math.round(ctrl.downloadProgress * 100) + "%")
                        : Translation.tr("[APLICAR ↵]")
                    accentBorder: true
                    onClicked: ctrl.applyEntry(ctrl.selected, ctrl.applyTarget)
                }
                TuiChip { label: "[×]"; onClicked: ctrl.close() }
            }

            // Row 2: Status + Breadcrumbs (in Library) + preview/palette toggles
            RowLayout {
                Layout.fillWidth: true; spacing: 5

                Row {
                    visible: ctrl.sourceTab === "library"
                    spacing: 3
                    TuiChip { label: "↑"; onClicked: Wallpapers.navigateUp() }
                    Repeater {
                        model: ctrl.crumbs
                        delegate: TuiChip {
                            required property var modelData
                            required property int index
                            label: (index > 0 ? "/ " : "") + modelData.label
                            active: index === ctrl.crumbs.length - 1
                            onClicked: ctrl.openFolder(modelData.path)
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: {
                        if (ctrl.searching) return Translation.tr("BUSCANDO EN ") + ctrl.provider.toUpperCase() + "..."
                        if (ctrl.selected)
                            return "[" + (ctrl.selectedIndex + 1) + "/" + ctrl.count + "] " + ctrl.selected.title
                                + (ctrl.selected.video ? " [MP4]" : (ctrl.selected.gif ? " [GIF]" : ""))
                        return ctrl.pathMode ? Translation.tr("PULSA ENTER PARA ABRIR RUTA") : Translation.tr("SIN RESULTADOS")
                    }
                    color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true; elide: Text.ElideRight
                }

                TuiChip {
                    label: ctrl.livePreview ? "[PRV:ON]" : "[PRV:OFF]"
                    active: ctrl.livePreview
                    onClicked: {
                        ctrl.livePreview = !ctrl.livePreview
                        ArawatoConfig.setValue("background.livePreview", ctrl.livePreview)
                        if (ctrl.livePreview) ctrl.schedulePreview()
                        else Wallpapers.cancelWallpaperPreview()
                    }
                }
                TuiChip {
                    label: ctrl.syncPalette ? "[PAL:AUTO]" : "[PAL:LOCK]"
                    active: ctrl.syncPalette
                    onClicked: {
                        ctrl.syncPalette = !ctrl.syncPalette
                        ArawatoConfig.setValue("background.syncPalette", ctrl.syncPalette)
                        if (ctrl.syncPalette) ctrl.schedulePreview()
                        else ArawatoStyle.instantThemeOverride = ""
                    }
                }
            }

            // Optional compact subfolder strip when library folder has subfolders
            ListView {
                visible: ctrl.sourceTab === "library" && ctrl.libraryFolders.length > 0
                Layout.fillWidth: true
                implicitHeight: visible ? 22 : 0
                orientation: ListView.Horizontal
                spacing: 4
                clip: true
                model: ctrl.libraryFolders
                delegate: TuiChip {
                    required property var modelData
                    label: "▸ " + modelData.name.toUpperCase()
                    onClicked: ctrl.openFolder(modelData.path)
                }
            }

            // Main view area (Inclinado / Galería / Cuadrícula)
            Item {
                Layout.fillWidth: true; Layout.fillHeight: true

                Loader {
                    anchors.fill: parent
                    active: win.visible && ctrl.viewMode === "reel"
                    sourceComponent: WallpaperReelView {
                        entries: ctrl.entries; selectedIndex: ctrl.selectedIndex; applyTarget: ctrl.applyTarget; monitorName: win.monitorName
                        onItemSelected: idx => ctrl.select(idx)
                        onItemApplied: entry => ctrl.applyEntry(entry, ctrl.applyTarget)
                    }
                }
                Loader {
                    anchors.fill: parent
                    active: win.visible && ctrl.viewMode === "gallery"
                    sourceComponent: WallpaperGalleryView {
                        entries: ctrl.entries; selected: ctrl.selected; selectedIndex: ctrl.selectedIndex
                        onItemSelected: idx => ctrl.select(idx)
                        onItemApplied: entry => ctrl.applyEntry(entry, ctrl.applyTarget)
                    }
                }
                Loader {
                    anchors.fill: parent
                    active: win.visible && ctrl.viewMode === "grid"
                    sourceComponent: WallpaperGridView {
                        entries: ctrl.entries; selectedIndex: ctrl.selectedIndex
                        onItemSelected: idx => ctrl.select(idx)
                        onItemApplied: entry => ctrl.applyEntry(entry, ctrl.applyTarget)
                    }
                }
            }

            // Bottom bar: quick places + text/path search + layout views
            RowLayout {
                Layout.fillWidth: true; spacing: 4
                TuiChip { label: "WLP"; active: ctrl.sourceTab === "library" && ctrl.folderPath === Wallpapers.wallpapersHome; onClicked: ctrl.openFolder(Wallpapers.wallpapersHome) }
                TuiChip { label: "PIC"; active: ctrl.sourceTab === "library" && ctrl.folderPath === (ctrl.homePath + "/Pictures"); onClicked: ctrl.openFolder(ctrl.homePath + "/Pictures") }

                Rectangle {
                    Layout.fillWidth: true; implicitHeight: 22; color: ArawatoStyle.carbon; border.width: 1; border.color: searchInput.activeFocus ? ArawatoStyle.crimson : ArawatoStyle.dim
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 6; spacing: 4
                        Text { text: ctrl.pathMode ? "DIR>" : "⌕"; color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
                        TextInput {
                            id: searchInput
                            Layout.fillWidth: true
                            color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; selectByMouse: true
                            onTextChanged: ctrl.setQueryText(text)
                            onAccepted: { ctrl.submitSearch(); keyScope.forceActiveFocus() }
                            Keys.onEscapePressed: keyScope.forceActiveFocus()
                            Text {
                                visible: searchInput.text.length === 0
                                text: ctrl.isOnline ? Translation.tr("BUSCAR EN ") + ctrl.provider.toUpperCase() + "..." : Translation.tr("BUSCAR O ESCRIBIR RUTA (~/...)...")
                                color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall
                            }
                        }
                    }
                }

                TuiChip { label: "🎲"; onClicked: { if (ctrl.count > 0) { ctrl.select(Math.floor(Math.random() * ctrl.count)); ctrl.applyEntry(ctrl.selected, ctrl.applyTarget) } } }
                TuiChip { label: "/// " + Translation.tr("INCLINADO"); active: ctrl.viewMode === "reel"; onClicked: ctrl.setViewMode("reel") }
                TuiChip { label: "◫ " + Translation.tr("GALERÍA"); active: ctrl.viewMode === "gallery"; onClicked: ctrl.setViewMode("gallery") }
                TuiChip { label: "⊞ " + Translation.tr("CUADRÍCULA"); active: ctrl.viewMode === "grid"; onClicked: ctrl.setViewMode("grid") }
            }
        }
    }
}
