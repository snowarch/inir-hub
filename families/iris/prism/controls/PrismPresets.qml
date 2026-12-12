pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.services
import qs.modules.iris.settings
import qs.modules.iris.edit
import qs.modules.iris.prism.core

// Style's presets (his 11-20: a wall of cards was the first thing on the page): one poster of the pointed look, else
// the worn one, and under it every look as a key with its name set in its own type and one dot of its accent.
Column {
    id: root
    property var pointed: null
    readonly property var shown: root.pointed ?? IrisThemes.active ?? IrisThemes.all[0]
    spacing: PrismTheme.dp(10)

    IrisThemeCard {
        width: root.width
        height: PrismTheme.dp(136)
        theme: root.shown
        settingsHistory: true
        lit: true
        onShareRequested: Quickshell.clipboardText = IrisThemes.exportText(root.shown)
    }

    Flow {
        width: root.width
        spacing: PrismTheme.dp(6)
        Repeater {
            id: keys
            model: IrisThemes.all
            delegate: Item {
                id: look
                required property var modelData
                required property int index
                readonly property var swatch: IrisThemes.swatch(look.modelData)
                readonly property bool worn: IrisThemes.activeId === look.modelData.id
                implicitWidth: name.implicitWidth + PrismTheme.dp(45)
                implicitHeight: PrismTheme.dp(38)
                activeFocusOnTab: true
                Keys.onReturnPressed: IrisOptions.wearTheme(look.modelData)
                Keys.onSpacePressed: IrisOptions.wearTheme(look.modelData)
                Keys.onLeftPressed: keys.itemAt(look.index - 1)?.forceActiveFocus()
                Keys.onRightPressed: keys.itemAt(look.index + 1)?.forceActiveFocus()
                onActiveFocusChanged: {
                    if (look.activeFocus) root.pointed = look.modelData
                    else if (root.pointed === look.modelData && !area.containsMouse) root.pointed = null
                }
                PrismKey {
                    anchors.fill: parent
                    face: look.worn ? PrismTheme.solid : PrismTheme.keyQuiet
                    hovered: area.containsMouse || look.activeFocus
                    down: area.pressed
                }
                Rectangle {
                    visible: look.activeFocus
                    anchors.fill: parent
                    radius: height / 2
                    color: "transparent"
                    border.width: PrismTheme.dp(2)
                    border.color: PrismTheme.accent
                }
                // Its accent, once.
                Rectangle {
                    id: dot
                    x: PrismTheme.dp(14)
                    anchors.verticalCenter: parent.verticalCenter
                    width: PrismTheme.dp(8)
                    height: width
                    radius: width / 2
                    color: look.swatch.accent
                }
                PrismText {
                    id: name
                    anchors.left: dot.right
                    anchors.leftMargin: PrismTheme.dp(9)
                    anchors.verticalCenter: parent.verticalCenter
                    text: String(look.modelData.name ?? "")
                    color: look.worn ? PrismTheme.inkSolid : PrismTheme.ink
                    font.family: look.swatch.titleFont
                    font.pixelSize: PrismTheme.dp(15)
                    font.weight: Font.DemiBold
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onContainsMouseChanged: {
                        if (area.containsMouse) root.pointed = look.modelData
                        else if (root.pointed === look.modelData && !look.activeFocus) root.pointed = null
                    }
                    // On Settings' history: Ctrl+Z takes it back.
                    onClicked: IrisOptions.wearTheme(look.modelData)
                }
                Accessible.role: Accessible.Button
                Accessible.name: name.text
            }
        }
    }
}
