import QtQuick
import qs.modules.iris.style
import qs.modules.iris.components

// A thing to do, said in words: a capsule. The one that leads is the page's solid key; the rest stand a step off the page.
Rectangle {
    id: root

    property string text: ""
    property string hint: ""
    property bool lead: false
    readonly property real d: IrisStyle.density
    signal clicked()

    implicitHeight: Math.round(44 * root.d)
    implicitWidth: words.implicitWidth + Math.round(44 * root.d)
    radius: height / 2
    color: root.lead ? (hand.containsMouse ? Qt.alpha(IrisTone.solid, 0.88) : IrisTone.solid) : hand.pressed || hand.containsMouse ? IrisTone.hover : IrisTone.key
    Behavior on color { ColorAnimation { duration: IrisStyle.duration(140); easing.type: IrisStyle.feedbackEasing } }
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: root.text
    Accessible.onPressAction: root.clicked()
    Keys.onReturnPressed: root.clicked()
    Keys.onSpacePressed: root.clicked()
    Rectangle { anchors.fill: parent; anchors.margins: -Math.round(3 * root.d); visible: root.activeFocus; radius: height / 2; color: "transparent"; border.width: 2; border.color: IrisTone.spark }
    AlbumWords {
        id: words
        anchors.centerIn: parent
        text: root.text
        color: root.lead ? IrisTone.solidInk : IrisTone.ink
    }
    AlbumWords {
        anchors.right: parent.right
        anchors.rightMargin: Math.round(18 * root.d)
        anchors.verticalCenter: parent.verticalCenter
        visible: root.hint.length > 0
        text: root.hint
        color: Qt.alpha(words.color, 0.6)
    }
    MouseArea { id: hand; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
