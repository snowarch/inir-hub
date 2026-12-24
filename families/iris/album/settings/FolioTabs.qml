pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import qs.modules.iris.components
import qs.modules.iris.style
import qs.modules.iris.prism.core
import qs.modules.iris.prism.model
import qs.modules.iris.prism.controls

// A section's pages under its name, a capsule each, the open one on the page's solid key. One Tab stop: the arrows walk
// them, Enter opens. A long language takes another line.
Flow {
    id: root
    property var pages: []
    property string current: ""
    signal picked(string page)

    readonly property int here: root.pages.findIndex(page => page.pageId === root.current)
    property int keyed: Math.max(0, root.here)
    onHereChanged: if (root.here >= 0) root.keyed = root.here
    spacing: PrismTheme.dp(6)

    function walk(to: int): void {
        if (to < 0 || to >= tabs.count) return
        root.keyed = to
        tabs.itemAt(to).forceActiveFocus(Qt.TabFocusReason)
    }

    Repeater {
        id: tabs
        model: root.pages
        delegate: Rectangle {
            id: tab
            required property var modelData
            required property int index
            readonly property bool here: tab.index === root.here
            readonly property bool off: PrismModel.isOff(String(tab.modelData.pageId))
            width: word.implicitWidth + PrismTheme.dp(30)
            height: PrismTheme.dp(34)
            radius: height / 2
            color: tab.here ? IrisTone.solid : area.pressed ? IrisTone.hover : area.containsMouse ? IrisTone.key : IrisTone.card
            Behavior on color { ColorAnimation { duration: PrismTheme.ms(160); easing.type: Easing.OutCubic } }
            activeFocusOnTab: activeFocus || tab.index === root.keyed
            Accessible.role: Accessible.PageTab
            Accessible.name: word.text
            Accessible.selected: tab.here
            Accessible.onPressAction: root.picked(String(tab.modelData.pageId))
            Keys.onReturnPressed: root.picked(String(tab.modelData.pageId))
            Keys.onSpacePressed: root.picked(String(tab.modelData.pageId))
            Keys.onLeftPressed: root.walk(tab.index - 1)
            Keys.onRightPressed: root.walk(tab.index + 1)
            Rectangle {
                anchors.fill: parent
                anchors.margins: -PrismTheme.dp(3)
                visible: tab.activeFocus
                radius: height / 2
                color: "transparent"
                border.width: PrismTheme.dp(2)
                border.color: IrisTone.spark
            }
            PrismText {
                id: word
                anchors.centerIn: parent
                text: Translation.tr(String(tab.modelData.name)) + (tab.off ? " · " + Translation.tr("Off") : "")
                color: tab.here ? IrisTone.solidInk : tab.off ? PrismTheme.ink3 : PrismTheme.ink
                font.weight: Font.DemiBold
            }
            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.picked(String(tab.modelData.pageId))
            }
        }
    }
}
