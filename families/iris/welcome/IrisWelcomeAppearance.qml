import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.welcome
import qs.modules.iris.edit
import qs.modules.iris.settings
import qs.modules.iris.components as Iris

Flickable {
    id: page
    Iris.IrisScrollFeel {}
    readonly property var root: WelcomeHost.wizard
    readonly property int columns: width < 560 ? 1 : width < 820 ? 2 : 3
    readonly property int rows: Math.ceil((root.familyWelcome?.irisWelcomeThemes?.length ?? 6) / page.columns)
    readonly property int gap: root.compact ? 12 : 14
    width: root.stepWidth
    contentHeight: column.implicitHeight
    clip: true
    interactive: contentHeight > height
    topMargin: root.compact ? 8 : 12
    bottomMargin: 8

    ColumnLayout {
        id: column
        width: parent.width
        spacing: root.compact ? 12 : 16

        GridLayout {
            Layout.fillWidth: true
            columns: page.columns
            columnSpacing: page.gap
            rowSpacing: page.gap
            uniformCellWidths: true

            Repeater {
                model: root.familyWelcome?.irisWelcomeThemes
                IrisThemeCard {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.max(156, Math.floor((page.height - page.topMargin - page.bottomMargin
                        - note.implicitHeight - column.spacing - (page.rows - 1) * page.gap) / page.rows))
                    theme: modelData
                    screen: root.focusedScreen
                    shareable: false
                    over: root.familyWelcome?.keptArrangement ?? null
                    wearer: theme => root.familyWelcome.applyIrisTheme(theme.id)
                }
            }
        }

        WelcomeText {
            id: note
            Layout.fillWidth: true
            text: !(root.familyWelcome?.themeAsWorn ?? true) ? Translation.tr("Custom theme")
                : Translation.tr("Material, shape and motion. More themes in Studio.")
            font.pixelSize: root.welcomeFontCaption
            color: root.welcomeSecondaryText
            elide: Text.ElideRight
        }
    }
}
