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
    readonly property string outputName: root.screenData?.name ?? ""
    readonly property real reserveTop: root.topInset + Looks.dp(12) + toolbar.height
        + (wallpapers.visible ? wallpapers.reserveTop : Looks.dp(8))
    readonly property bool clockEnabled: DesktopWidgetLayout.enabled(root.outputName, "waffle.clock")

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
                text: Translation.tr("Clock")
                checkable: true
                checked: root.clockEnabled
                onClicked: DesktopWidgetLayout.setEnabled(root.outputName, "waffle.clock", !root.clockEnabled)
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
                text: Translation.tr("Done")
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
}
