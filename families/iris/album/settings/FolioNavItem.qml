import QtQuick
import qs.services
import qs.modules.iris.components
import qs.modules.iris.style
import qs.modules.iris.prism.core
import qs.modules.iris.prism.controls

// A line of the sidebar: a section with its mark, or a page by its name alone, standing in under its section.
Item {
    id: root
    // None: the name starts where the marks end, and no mark is drawn.
    property string glyph: ""
    property string text: ""
    // The page on screen, or the folded section that holds it.
    property bool current: false
    // A section's own line; `within` while it holds the page on screen and shows its pages.
    property bool section: false
    property bool within: false
    property bool folds: false
    property bool open: false
    property string trailing: ""
    // Its subject is switched off (the Dock taken off the screen): the name steps back and says so.
    property bool off: false
    property real inset: PrismTheme.dp(9)
    signal clicked()
    signal folded()
    signal trailingClicked()
    signal focused()

    // macOS's sidebar rhythm: a line a little more than its name's height, so the whole list is seen at once.
    implicitHeight: PrismTheme.dp(root.section ? 38 : 32)
    readonly property bool pointed: area.containsMouse || endArea.containsMouse
    readonly property bool engaged: root.pointed || area.activeFocus || endArea.activeFocus
    readonly property bool ended: root.trailing.length > 0 || root.folds

    // Where you are stands on a card with the accent's water in it; the rest is words on the ground.
    FolioSlab {
        x: Math.max(0, root.inset - PrismTheme.dp(9))
        width: parent.width - x
        height: parent.height
        radius: PrismTheme.dp(11)
        visible: root.current || root.pointed || area.activeFocus
        lit: root.current
        pressed: area.pressed
        keyed: area.activeFocus
        ring: 1
        seed: 0.3
    }
    PrismGlyph {
        id: icon
        visible: root.glyph.length > 0
        x: root.inset
        anchors.verticalCenter: parent.verticalCenter
        width: PrismTheme.dp(20)
        horizontalAlignment: Text.AlignHCenter
        text: root.glyph
        iconSize: PrismTheme.dp(18)
        filled: root.current || root.within
        color: root.off ? PrismTheme.ink3 : IrisTone.spark
    }
    PrismText {
        x: root.glyph.length > 0 ? icon.x + icon.width + PrismTheme.dp(10) : root.inset
        width: parent.width - x - PrismTheme.dp(root.ended && root.engaged ? 34 : 10) - (offWord.visible ? offWord.width + PrismTheme.dp(6) : 0)
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        // One size at rest, pointed and chosen (macOS sidebars): the name never jumps under the pointer; weight and
        // colour say where you are. A long name in a long language is cut at its end, never shrunk.
        font.pixelSize: PrismTheme.row
        font.weight: root.current || root.within ? Font.DemiBold : Font.Medium
        color: root.current || root.within || root.engaged ? PrismTheme.ink : root.off ? PrismTheme.ink3 : PrismTheme.inkNav
        Behavior on color { ColorAnimation { duration: PrismTheme.ms(160); easing.type: Easing.OutCubic } }
    }
    PrismText {
        id: offWord
        visible: root.off && !(root.ended && root.engaged)
        anchors.right: parent.right
        anchors.rightMargin: PrismTheme.dp(10)
        anchors.verticalCenter: parent.verticalCenter
        text: Translation.tr("Off")
        color: PrismTheme.ink3
        font.pixelSize: PrismTheme.small
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        Accessible.role: Accessible.PageTab
        Accessible.name: root.text
        Accessible.description: root.off ? Translation.tr("Off") : !root.folds ? "" : root.open ? Translation.tr("Open") : Translation.tr("Folded")
        Accessible.selected: root.current
        Accessible.onPressAction: root.clicked()
        activeFocusOnTab: true
        onActiveFocusChanged: if (activeFocus) root.focused()
        Keys.onReturnPressed: root.clicked()
        Keys.onSpacePressed: root.clicked()
        Keys.onRightPressed: if (root.folds && !root.open) root.folded()
        Keys.onLeftPressed: if (root.folds && root.open) root.folded()
        onClicked: root.clicked()
    }
    // The line's end, there only while the line is pointed: a section's arrow, a pinned row's way out.
    Item {
        visible: root.ended
        anchors.right: parent.right
        width: PrismTheme.dp(34)
        height: parent.height
        PrismGlyph {
            anchors.centerIn: parent
            text: root.folds ? "keyboard_arrow_down" : root.trailing
            iconSize: PrismTheme.dp(root.folds ? 18 : 15)
            rotation: root.folds && root.open ? 180 : 0
            opacity: root.engaged ? 1 : 0
            color: endArea.activeFocus ? PrismTheme.navVoice : endArea.containsMouse ? PrismTheme.ink : PrismTheme.ink2
            Behavior on rotation { enabled: PrismTheme.motion; NumberAnimation { duration: PrismTheme.ms(220); easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: PrismTheme.ms(140); easing.type: Easing.OutCubic } }
        }
        MouseArea {
            id: endArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            // A section folds with the keys on its own line: one stop a line. A pinned row's way out is its own stop.
            activeFocusOnTab: activeFocus || !root.folds && root.ended
            Accessible.role: Accessible.Button
            Accessible.name: root.folds ? (root.open ? Translation.tr("Open") : Translation.tr("Folded")) : Translation.tr("Unpin")
            Accessible.onPressAction: endArea.act()
            Keys.onReturnPressed: endArea.act()
            Keys.onSpacePressed: endArea.act()
            onClicked: endArea.act()
            function act(): void { if (root.folds) root.folded(); else root.trailingClicked() }
        }
    }
}
