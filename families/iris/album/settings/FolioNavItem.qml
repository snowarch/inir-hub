import QtQuick
import qs.services
import qs.modules.iris.components
import qs.modules.iris.style
import qs.modules.iris.prism.core
import qs.modules.iris.prism.controls

// A line of the sidebar: a section with its mark, a page of the open section under it, or a pinned setting.
Item {
    id: root
    property string section: ""
    // A page of the section above it: words alone, on the line the sections' names start.
    property bool nested: false
    property string glyph: ""
    property string text: ""
    // The section on screen.
    property bool current: false
    property bool reading: true
    // Off where the open page's own line, under it, is the one that stands on a plate.
    property bool plated: true
    // What stands at the line's end while it is pointed: a pinned row's way out.
    property string trailing: ""
    // Its subject is switched off (the Dock taken off the screen): the name steps back and says so.
    property bool off: false
    signal clicked()
    signal trailingClicked()
    signal focused()

    implicitHeight: PrismTheme.dp(root.nested ? 32 : 36)
    readonly property bool engaged: area.containsMouse || endArea.containsMouse || area.activeFocus || endArea.activeFocus
    readonly property bool ended: root.trailing.length > 0

    // Where you are stands on a plate; the rest is words on the sidebar's own.
    FolioSlab {
        anchors.fill: parent
        anchors.leftMargin: root.nested ? mark.x + mark.width + PrismTheme.dp(2) : 0
        radius: PrismTheme.dp(root.nested ? 9 : 11)
        face: Qt.alpha(IrisTone.key, IrisTone.light ? 0.6 : 0.7)
        faceOver: face
        visible: root.current && root.plated || root.engaged
        lit: root.current && root.plated
        pressed: area.pressed
        keyed: area.activeFocus
        ring: 1
    }
    Loader {
        id: mark
        x: PrismTheme.dp(8)
        anchors.verticalCenter: parent.verticalCenter
        width: PrismTheme.dp(24)
        height: width
        active: !root.nested
        opacity: root.off ? 0.5 : 1
        sourceComponent: root.section.length > 0 ? tile : plain
        Component { id: tile; FolioMark { chapter: root.section; current: root.current; reading: root.reading } }
        Component {
            id: plain
            Item {
                PrismGlyph {
                    anchors.centerIn: parent
                    text: root.glyph
                    iconSize: PrismTheme.dp(20)
                    filled: true
                    color: IrisTone.spark
                }
            }
        }
    }
    PrismText {
        x: mark.x + mark.width + PrismTheme.dp(root.nested ? 12 : 11)
        width: parent.width - x - PrismTheme.dp(root.ended && root.engaged ? 34 : 10) - (offWord.visible ? offWord.width + PrismTheme.dp(6) : 0)
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        // One size at rest, pointed and chosen (macOS sidebars): the name never jumps under the pointer.
        font.pixelSize: PrismTheme.row
        font.weight: root.current ? Font.DemiBold : root.nested ? Font.Normal : Font.Medium
        color: root.current || root.engaged ? PrismTheme.ink : root.off ? PrismTheme.ink3 : root.nested ? PrismTheme.ink2 : PrismTheme.inkNav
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
        Accessible.description: root.off ? Translation.tr("Off") : ""
        Accessible.selected: root.current
        Accessible.onPressAction: root.clicked()
        activeFocusOnTab: true
        onActiveFocusChanged: if (activeFocus) root.focused()
        Keys.onReturnPressed: root.clicked()
        Keys.onSpacePressed: root.clicked()
        onClicked: root.clicked()
    }
    Item {
        visible: root.ended
        anchors.right: parent.right
        width: PrismTheme.dp(34)
        height: parent.height
        PrismGlyph {
            anchors.centerIn: parent
            text: root.trailing
            iconSize: PrismTheme.dp(16)
            opacity: root.engaged ? 1 : 0
            color: endArea.containsMouse || endArea.activeFocus ? PrismTheme.ink : PrismTheme.ink2
            Behavior on opacity { NumberAnimation { duration: PrismTheme.ms(140); easing.type: Easing.OutCubic } }
        }
        MouseArea {
            id: endArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            activeFocusOnTab: activeFocus || root.ended
            Accessible.role: Accessible.Button
            Accessible.name: Translation.tr("Unpin")
            Accessible.onPressAction: root.trailingClicked()
            Keys.onReturnPressed: root.trailingClicked()
            Keys.onSpacePressed: root.trailingClicked()
            onClicked: root.trailingClicked()
        }
    }
}
