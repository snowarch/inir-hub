pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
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
    property bool libraryOpen: false
    property real shelfProgress: libraryOpen ? 1 : 0
    Behavior on shelfProgress { NumberAnimation { duration: Looks.effectiveDuration(200); easing.type: Easing.OutCubic } }
    readonly property real reserveRight: (shelf.width + Looks.dp(14)) * shelfProgress
    onReserveRightChanged: DesktopEditStage.setAside(outputName, 0, reserveRight)
    Component.onDestruction: DesktopEditStage.setAside(outputName, 0, 0)
    function handleEscape(): bool {
        if (shelf.inspected !== null) { shelf.inspected.closeQuickControls(); return true }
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
        width: actions.implicitWidth + Looks.dp(16)
        height: actions.implicitHeight + Looks.dp(12)
        radius: Looks.radius.large
        color: Looks.colors.bg1
        border.width: 1
        border.color: Looks.settings.stroke

        RowLayout {
            id: actions
            anchors.centerIn: parent
            spacing: Looks.dp(4)

            WButton {
                text: Translation.tr("Widgets")
                icon.name: "board"
                checkable: true
                checked: root.libraryOpen
                onClicked: root.libraryOpen = !root.libraryOpen
            }
            WButton {
                text: Translation.tr("Undo")
                enabled: DesktopEditHistory.undoStack.length > 0
                onClicked: DesktopEditHistory.undo()
            }
            WButton {
                text: Translation.tr("Redo")
                enabled: DesktopEditHistory.redoStack.length > 0
                onClicked: DesktopEditHistory.redo()
            }
            WButton {
                text: Translation.tr("Cancel")
                onClicked: DesktopEditHistory.cancel()
            }
            WButton {
                text: DesktopEditHistory.exitPending ? Translation.tr("Save") : Translation.tr("Done")
                colBackground: Looks.colors.accent
                colBackgroundHover: Looks.colors.accentHover
                colBackgroundActive: Looks.colors.accentActive
                colForeground: Looks.colors.accentFg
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

    WaffleWidgetLibrary {
        id: shelf
        anchors.top: toolbar.bottom
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.topMargin: Looks.dp(10)
        anchors.rightMargin: Looks.dp(14)
        anchors.bottomMargin: Looks.dp(52)
        width: Math.min(parent.width - Looks.dp(28), Looks.dp(324))
        visible: root.shelfProgress > 0
        opacity: root.shelfProgress
        enabled: root.libraryOpen
        canvas: root.canvas
        outputName: root.outputName
        onCloseRequested: root.libraryOpen = false
    }
}
