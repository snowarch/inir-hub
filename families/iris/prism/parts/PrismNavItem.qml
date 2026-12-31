import QtQuick
import qs.services
import qs.modules.iris.prism.core
import qs.modules.iris.prism.controls

// One place in the sidebar. The place you are on lies on a flat wash of its chapter's tone with its name in ink: one
// mark, so an open chapter reads as a list and not as a drawing of one.
Item {
    id: root
    // A page under its chapter goes by its name alone: the chapter's mark already says what it is about.
    property string glyph: ""
    property string text: ""
    property color tone: PrismTheme.accent
    readonly property color voice: PrismTheme.inkOf(root.tone)
    property bool current: false
    property string trailing: ""
    // An act of the list itself, not a place in it.
    property bool quiet: false
    // Its subject is switched off (the Dock taken off the screen): the name steps back and says so.
    property bool off: false
    // Where the names of the list start.
    property real step: PrismTheme.dp(39)
    signal clicked()
    signal trailingClicked()
    signal focused()

    implicitHeight: PrismTheme.dp(30)
    readonly property bool pointed: area.containsMouse || (tail.item?.pointed ?? false)
    readonly property bool engaged: root.pointed || area.activeFocus || (tail.item?.focused ?? false)
    readonly property real start: root.glyph.length > 0 ? 0 : root.step - PrismTheme.dp(10)

    PrismFade {
        x: root.start
        width: parent.width - x
        height: parent.height
        radius: PrismTheme.dp(8)
        far: 1
        tone: area.pressed ? PrismTheme.fillPress : root.current ? PrismTheme.wash(root.tone)
            : root.engaged ? PrismTheme.fillHover : Qt.alpha(PrismTheme.fillHover, 0)
        border.width: area.activeFocus ? 1 : 0
        border.color: root.voice
    }
    Loader {
        active: root.glyph.length > 0
        x: PrismTheme.dp(9)
        anchors.verticalCenter: parent.verticalCenter
        sourceComponent: PrismGlyph {
            width: PrismTheme.dp(20)
            horizontalAlignment: Text.AlignHCenter
            text: root.glyph
            iconSize: PrismTheme.dp(18)
            filled: root.current
            color: root.current ? root.voice : root.engaged ? PrismTheme.ink : PrismTheme.ink2
            Behavior on color { enabled: !Recolour.moving; ColorAnimation { duration: PrismTheme.ms(160); easing.type: Easing.OutCubic } }
        }
    }
    PrismText {
        x: root.step
        width: parent.width - x - PrismTheme.dp(root.trailing.length > 0 ? 36 : 10) - (root.off ? offWord.width + PrismTheme.dp(6) : 0)
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        // One size at rest, pointed and chosen: the name never jumps under the pointer. A long name is cut at its end,
        // never shrunk.
        font.pixelSize: root.quiet ? PrismTheme.small : PrismTheme.row
        elide: Text.ElideRight
        font.weight: root.current ? Font.DemiBold : Font.Medium
        color: root.current || root.engaged ? PrismTheme.ink : root.glyph.length > 0 && !root.off ? PrismTheme.ink : PrismTheme.ink2
        Behavior on color { enabled: !Recolour.moving; ColorAnimation { duration: PrismTheme.ms(160); easing.type: Easing.OutCubic } }
    }
    PrismText {
        id: offWord
        visible: root.off
        anchors.right: parent.right
        anchors.rightMargin: PrismTheme.dp(10)
        anchors.verticalCenter: parent.verticalCenter
        text: Translation.tr("Off")
        color: PrismTheme.ink2
        font.pixelSize: PrismTheme.small
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        Accessible.role: root.quiet ? Accessible.Button : Accessible.PageTab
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
    Loader {
        id: tail
        active: root.trailing.length > 0
        anchors.right: parent.right
        width: PrismTheme.dp(34)
        height: parent.height
        sourceComponent: Item {
            readonly property bool pointed: tailArea.containsMouse
            readonly property bool focused: tailArea.activeFocus
            PrismGlyph {
                visible: root.engaged
                anchors.right: parent.right
                anchors.rightMargin: PrismTheme.dp(10)
                anchors.verticalCenter: parent.verticalCenter
                text: root.trailing
                iconSize: PrismTheme.dp(15)
                color: tailArea.activeFocus ? PrismTheme.navVoice : tailArea.containsMouse ? PrismTheme.ink : PrismTheme.ink2
            }
            MouseArea {
                id: tailArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                Accessible.role: Accessible.Button
                Accessible.name: Translation.tr("Unpin")
                Accessible.onPressAction: root.trailingClicked()
                activeFocusOnTab: visible
                Keys.onReturnPressed: root.trailingClicked()
                Keys.onSpacePressed: root.trailingClicked()
                onClicked: root.trailingClicked()
            }
        }
    }
}
