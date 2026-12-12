import QtQuick
import qs.services
import qs.modules.iris.prism.core
import qs.modules.iris.prism.controls

Item {
    id: root
    property string glyph: "circle"
    property string text: ""
    property color tone: PrismTheme.accent
    readonly property color voice: PrismTheme.inkOf(root.tone)
    property bool current: false
    property string trailing: ""
    property bool changed: false
    signal clicked()
    signal trailingClicked()
    signal focused()

    // macOS's sidebar rhythm: a page a little more than its name's height, so the whole list is seen in fewer screens.
    implicitHeight: PrismTheme.dp(32)
    readonly property bool pointed: area.containsMouse || (tail.item?.pointed ?? false)
    readonly property bool engaged: root.pointed || area.activeFocus || (tail.item?.focused ?? false)

    PrismFade {
        anchors.fill: parent
        tone: area.pressed ? PrismTheme.fillPress : root.engaged && !root.current ? PrismTheme.fillHover : Qt.alpha(PrismTheme.fillHover, 0)
        border.width: area.activeFocus ? 1 : 0
        border.color: root.voice
    }
    onCurrentChanged: if (root.current && PrismTheme.motion) pop.restart()
    // The page's mark in ink, quiet at rest (a tinted mark on every line read as one blue column, and a plate per line
    // as a grid of boxes): only the page you are on lights its mark, in its chapter's tone.
    PrismGlyph {
        id: icon
        x: PrismTheme.dp(9)
        anchors.verticalCenter: parent.verticalCenter
        width: PrismTheme.dp(20)
        horizontalAlignment: Text.AlignHCenter
        text: root.glyph
        iconSize: PrismTheme.dp(18)
        filled: root.current
        color: root.current ? root.voice : root.engaged ? PrismTheme.ink : PrismTheme.ink2
        Behavior on color { ColorAnimation { duration: PrismTheme.ms(160); easing.type: Easing.OutCubic } }
        SequentialAnimation {
            id: pop
            NumberAnimation { target: icon; property: "scale"; to: 0.84; duration: PrismTheme.ms(70); easing.type: Easing.OutQuad }
            NumberAnimation { target: icon; property: "scale"; to: 1; duration: PrismTheme.ms(280); easing.type: Easing.OutBack; easing.overshoot: 2.2 }
        }
    }
    PrismText {
        anchors.left: icon.right
        anchors.leftMargin: PrismTheme.dp(10)
        anchors.right: parent.right
        anchors.rightMargin: PrismTheme.dp(root.trailing.length > 0 ? 36 : root.changed ? 24 : 8)
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        // One size at rest, pointed and chosen (macOS sidebars): the name never jumps under the pointer; weight and
        // colour say where you are. A long name in a long language is cut at its end, never shrunk.
        font.pixelSize: PrismTheme.row
        elide: Text.ElideRight
        font.weight: root.current ? Font.DemiBold : Font.Medium
        color: root.current ? root.voice : root.engaged ? PrismTheme.ink : PrismTheme.inkNav
        Behavior on color { ColorAnimation { duration: PrismTheme.ms(160); easing.type: Easing.OutCubic } }
    }
    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: PrismTheme.dp(12)
        anchors.verticalCenter: parent.verticalCenter
        width: PrismTheme.dp(5)
        height: width
        radius: width / 2
        visible: scale > 0 && !(tail.active && root.engaged)
        scale: root.changed ? 1 : 0
        // Quiet at rest: with many pages changed, bright dots out-shouted the names.
        color: root.current || root.pointed ? PrismTheme.ink : PrismTheme.ink2
        Behavior on scale { NumberAnimation { duration: PrismTheme.ms(220); easing.type: Easing.OutBack } }
        Behavior on color { ColorAnimation { duration: PrismTheme.ms(140); easing.type: Easing.OutCubic } }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        Accessible.role: Accessible.PageTab
        Accessible.name: root.text
        Accessible.description: root.changed ? Translation.tr("Changed here") : ""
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
