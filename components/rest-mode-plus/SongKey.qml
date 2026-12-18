// A round button of the song card
import QtQuick
import qs.modules.common
import qs.modules.common.widgets

Rectangle {
    id: key
    property real d: 1
    property string glyph
    property string label
    property bool main: false
    property bool usable: true
    signal pressed()

    anchors.verticalCenter: parent.verticalCenter
    width: Math.round((key.main ? 52 : 42) * key.d)
    height: width
    radius: width / 2
    opacity: key.usable ? 1 : 0.35
    color: key.main ? FamilyStyle.accent : touch.containsMouse ? FamilyStyle.onMediaFill : "transparent"
    scale: touch.pressed ? FamilyStyle.pressScale(0.9) : 1
    Behavior on scale { NumberAnimation { duration: FamilyStyle.feedbackDuration; easing.type: FamilyStyle.feedbackEasing } }
    Behavior on color { ColorAnimation { duration: FamilyStyle.feedbackDuration } }
    Accessible.role: Accessible.Button
    Accessible.name: key.label
    Accessible.onPressAction: if (key.usable) key.pressed()

    MaterialSymbol {
        anchors.centerIn: parent
        text: key.glyph
        fill: 1
        iconSize: Math.round((key.main ? 28 : 26) * key.d)
        color: key.main ? FamilyStyle.inkOnAccent : FamilyStyle.onMedia
    }
    MouseArea {
        id: touch
        anchors.fill: parent
        hoverEnabled: true
        enabled: key.usable
        cursorShape: Qt.PointingHandCursor
        onClicked: key.pressed()
    }
}
