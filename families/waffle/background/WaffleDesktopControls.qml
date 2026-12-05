pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import qs
import qs.modules.common
import qs.modules.shared.background.edit
import qs.modules.waffle.looks
import qs.services

Item {
    id: root

    required property var screenData
    required property real presentation
    property real topInset: 0
    required property var canvas
    property bool libraryOpen: width >= Lattice.s(720)
    readonly property bool compact: width < Lattice.s(760)
    readonly property bool searching: shelf.searching
        || (root.Window.window?.activeFocusItem?.cursorPosition !== undefined)
    Component.onCompleted: DesktopEditStage.setHost(root.outputName, true)
    function toggleGrid(): void {
        Config.setNestedValue("background.widgets.editGrid.snap", !(Config.options?.background?.widgets?.editGrid?.snap ?? true))
    }
    function focusSearch(): void { root.libraryOpen = true; shelf.focusSearch() }
    property real shelfProgress: libraryOpen ? 1 : 0
    Behavior on shelfProgress { NumberAnimation { duration: Lattice.calm; easing.type: Easing.OutCubic } }
    readonly property real reserveRight: (shelf.width + Looks.dp(14)) * shelfProgress
    onReserveRightChanged: DesktopEditStage.setAside(outputName, 0, reserveRight)
    Component.onDestruction: {
        DesktopEditStage.setAside(outputName, 0, 0)
        DesktopEditStage.setHost(outputName, false)
    }
    function handleEscape(): bool {
        if (shelf.inspected !== null) { shelf.inspected.closeQuickControls(); return true }
        if (shelf.searching) { shelf.escapeSearch(); return true }
        if (GlobalStates.selectedDesktopWidget.length) { GlobalStates.clearDesktopWidgetSelection(); return true }
        if (root.libraryOpen) { root.libraryOpen = false; return true }
        return false
    }
    Connections {
        target: DesktopEditStage
        function onInspectedChanged(): void {
            if (DesktopEditStage.inspected?.output === root.outputName) root.libraryOpen = true
        }
    }
    readonly property string outputName: root.screenData?.name ?? ""
    readonly property real reserveTop: root.topInset + Looks.dp(12) + toolbar.height
        + (wallpapers.visible ? wallpapers.reserveTop : Looks.dp(8))

    opacity: root.presentation

    Rectangle {
        id: toolbar
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.topInset + Looks.dp(12) - (1 - root.presentation) * height
        width: Math.min(root.width - Lattice.space5 * 2, actions.implicitWidth + Lattice.space5)
        height: actions.implicitHeight + Looks.dp(12)
        radius: Lattice.radiusPanel
        color: Lattice.sheet
        border.width: 1
        border.color: Lattice.strokeSurface

        RowLayout {
            id: actions
            anchors.centerIn: parent
            spacing: Looks.dp(4)

            LButton {
                text: root.compact ? "" : Translation.tr("Widgets")
                tip: Translation.tr("Widgets")
                icon: "board"
                checkable: true
                checked: root.libraryOpen
                onClicked: root.libraryOpen = !root.libraryOpen
            }
            LButton {
                kind: "subtle"
                icon: "arrow-undo"
                tip: Translation.tr("Undo")
                enabled: DesktopEditHistory.undoStack.length > 0
                onClicked: DesktopEditHistory.undo()
            }
            LButton {
                kind: "subtle"
                icon: "arrow-redo"
                tip: Translation.tr("Redo")
                enabled: DesktopEditHistory.redoStack.length > 0
                onClicked: DesktopEditHistory.redo()
            }
            LButton {
                kind: "subtle"
                icon: "grid"
                checkable: true
                checked: Config.options?.background?.widgets?.editGrid?.snap ?? true
                tip: Translation.tr("Snap to grid")
                onClicked: root.toggleGrid()
            }
            LButton {
                kind: "subtle"
                text: root.compact ? "" : Translation.tr("Cancel")
                icon: "dismiss"
                tip: Translation.tr("Cancel")
                onClicked: DesktopEditHistory.cancel()
            }
            LButton {
                text: root.compact ? "" : DesktopEditHistory.exitPending ? Translation.tr("Save") : Translation.tr("Done")
                tip: Translation.tr("Done")
                icon: "checkmark"
                kind: "accent"
                onClicked: DesktopEditHistory.finish()
            }
        }
    }

    EditWallpaperStrip {
        id: wallpapers
        anchors.fill: parent
        anchors.topMargin: root.topInset + Looks.dp(12) + toolbar.height
        screenData: root.screenData
        presentation: root.presentation
        thumbCorner: Looks.radius.medium
        durationFor: value => Looks.effectiveDuration(value)
        palette: ({
            accent: Looks.colors.accent,
            inkOnAccent: Looks.colors.accentFg,
            onMedia: Looks.colors.fg,
            onMediaFill: Looks.settings.stroke,
            onMediaTertiary: Looks.settings.strokeStrong,
            veil: Looks.colors.bg1,
            veilStrong: Looks.colors.bg1Hover
        })
    }

    Item { id: ghostLayer; anchors.fill: parent; z: 50 }

    WaffleWidgetLibrary {
        id: shelf
        anchors.top: toolbar.bottom
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.topMargin: Looks.dp(10)
        anchors.rightMargin: Looks.dp(14)
        anchors.bottomMargin: Lattice.barBottom ? Lattice.barReach + Lattice.space3 : Lattice.space5
        width: Math.min(parent.width * 0.44, Lattice.s(366))
        visible: root.shelfProgress > 0
        opacity: root.shelfProgress
        enabled: root.libraryOpen
        canvas: root.canvas
        ghostLayer: ghostLayer
        outputName: root.outputName
        onCloseRequested: root.libraryOpen = false
    }
}
