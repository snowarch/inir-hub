import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import qs.services
import qs.modules.iris.style
import qs.modules.iris.prism.core
import qs.modules.iris.prism.controls

// One setting as a line, at the sheet's size: its name and the control on the right, on a hairline. A line with `tappable` is an action as a whole (its glyph at the right); `danger` names it in red. What a
// line lays under itself (a folded choice's chips) goes in `under`, as a Loader active only while it is out: what is
// in there counts in the line's height.
Item {
    id: root
    property string label: ""
    property string detail: ""
    // What it is for, said when the name is pointed at.
    property string about: ""
    property bool changed: false
    // Named as the group it opens: it is that group's head.
    property bool leads: false
    // What it lays under itself is a set of pictures: they take the whole line and need no rule over them.
    property bool pictured: false
    property bool nameless: false
    property bool tappable: false
    property bool danger: false
    property string glyph: ""
    property bool rule: true
    property real controlWidth: control.children.length > 0 ? control.children[0].implicitWidth : 0
    default property alias control: control.data
    property alias under: underBox.data
    readonly property bool hovered: root.tappable && hover.hovered
    signal tapped()
    // The mark after a changed line's name puts its factory value back.
    signal restore()

    Layout.fillWidth: true
    readonly property real underHeight: {
        let sum = 0
        for (let i = 0; i < underBox.children.length; i++)
            sum += underBox.children[i].visible ? underBox.children[i].height : 0
        return sum
    }
    implicitHeight: line.height + (root.underHeight > 0 ? root.underHeight + PrismTheme.dp(12) : 0)
    // A line is born at its height; only one that opens or folds moves the ones under it.
    property bool settled: false
    Component.onCompleted: Qt.callLater(() => root.settled = true)
    Behavior on implicitHeight { enabled: root.settled; NumberAnimation { duration: PrismTheme.ms(220); easing.type: Easing.OutCubic } }

    HoverHandler { id: hover; enabled: root.tappable; cursorShape: Qt.PointingHandCursor }
    Rectangle {
        anchors.fill: line
        anchors.leftMargin: -PrismTheme.dp(4)
        anchors.rightMargin: -PrismTheme.dp(4)
        anchors.topMargin: PrismTheme.dp(2)
        anchors.bottomMargin: PrismTheme.dp(2)
        radius: PrismTheme.dp(12)
        color: root.tappable && tap.pressed ? (root.danger ? Qt.alpha(PrismTheme.tint("red"), 0.18) : PrismTheme.fillPress)
            : root.hovered ? (root.danger ? Qt.alpha(PrismTheme.tint("red"), 0.1) : PrismTheme.fill) : "transparent"
        Behavior on color { ColorAnimation { duration: PrismTheme.ms(160); easing.type: Easing.OutCubic } }
    }
    TapHandler { id: tap; enabled: root.tappable; gesturePolicy: TapHandler.WithinBounds; onTapped: root.tapped() }

    Item {
        id: line
        width: parent.width
        visible: !root.nameless
        height: root.nameless ? 0 : Math.max(PrismTheme.dp(42), name.implicitHeight + PrismTheme.dp(14))

        Item {
            id: figure
            // After the name's last word, so a changed line starts where every other does.
            x: Math.min(called.implicitWidth, called.width) + PrismTheme.dp(2)
            y: Math.round(name.y + (called.height - height) / 2)
            width: PrismTheme.dp(24)
            height: PrismTheme.dp(24)
            visible: root.changed
            PrismGlyph {
                anchors.centerIn: parent
                text: "restart_alt"
                iconSize: PrismTheme.dp(16)
                color: restoreHover.hovered || figure.activeFocus ? PrismTheme.ink : PrismTheme.accent
            }
            activeFocusOnTab: activeFocus || root.changed
            Accessible.role: Accessible.Button
            Accessible.name: Translation.tr("Revert") + " · " + root.label
            Accessible.onPressAction: if (root.changed) root.restore()
            Keys.onReturnPressed: if (root.changed) root.restore()
            Keys.onSpacePressed: if (root.changed) root.restore()
            HoverHandler { id: restoreHover; enabled: root.changed; cursorShape: Qt.PointingHandCursor }
            StyledToolTip { text: figure.Accessible.name; extraVisibleCondition: restoreHover.hovered }
            TapHandler { enabled: root.changed; onTapped: root.restore() }
        }
        Column {
            id: name
            anchors.left: parent.left
            anchors.right: control.left
            anchors.rightMargin: PrismTheme.dp(12) + (root.changed ? PrismTheme.dp(24) : 0)
            anchors.verticalCenter: parent.verticalCenter
            spacing: PrismTheme.dp(1)
            PrismText {
                id: called
                width: parent.width
                text: root.label
                color: root.danger ? PrismTheme.tint("red") : PrismTheme.ink
                font.pixelSize: root.leads ? IrisStyle.typeHeadline : PrismTheme.body
                font.weight: root.leads ? Font.Bold : Font.Medium
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                Accessible.description: root.about
                HoverHandler { id: asked; enabled: root.about.length > 0 }
                PrismHint { say: root.about; extraVisibleCondition: asked.hovered }
            }
            PrismText {
                width: parent.width
                visible: root.detail.length > 0
                text: root.detail
                color: PrismTheme.ink2
                font.pixelSize: PrismTheme.caption
                wrapMode: Text.WordWrap
                maximumLineCount: 3
            }
        }
        Item {
            id: control
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: root.tappable ? PrismTheme.dp(28) : root.controlWidth
            height: control.children.length > 0 ? control.children[0].implicitHeight : 0
        }
        PrismGlyph {
            visible: root.tappable && root.glyph.length > 0
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: PrismTheme.dp(28)
            height: PrismTheme.dp(28)
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: root.glyph
            filled: true
            iconSize: PrismTheme.dp(18)
            color: root.danger ? PrismTheme.tint("red") : root.hovered ? PrismTheme.ink : PrismTheme.ink2
        }
        Rectangle {
            visible: root.rule && !root.pictured
            anchors.left: name.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 1
            color: PrismTheme.line
        }
    }
    Item {
        id: underBox
        anchors.top: line.bottom
        anchors.topMargin: PrismTheme.dp(4)
        x: root.pictured ? 0 : name.x
        width: root.width - x
        height: root.underHeight
    }
}
