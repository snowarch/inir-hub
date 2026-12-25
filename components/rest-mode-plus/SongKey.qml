// A round button of the song card
import QtQuick
import QtQuick.Effects
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

Rectangle {
    id: key
    property real d: 1
    property string glyph
    property string label
    property bool main: false
    property bool usable: true
    property real glyphSize: 0 // set: a bare white glyph of this size, no disc
    property real disc: 0 // set: on a faint disc this wide; under the pointer it lifts and turns white, as on a TV
    readonly property bool lit: key.disc > 0 && key.usable && touch.containsMouse
    readonly property bool bare: key.glyphSize > 0
    signal pressed()

    anchors.verticalCenter: parent.verticalCenter
    width: Math.round((key.disc > 0 ? key.disc : key.bare ? key.glyphSize * 1.35 : key.main ? 52 : 42) * key.d)
    height: width
    radius: width / 2
    opacity: key.usable ? 1 : 0.35
    color: key.disc > 0 ? (key.lit ? FamilyStyle.onMedia : ColorUtils.applyAlpha(FamilyStyle.onMedia, 0.13)) : key.main && !key.bare ? FamilyStyle.accent : touch.containsMouse ? FamilyStyle.onMediaFill : "transparent"
    scale: touch.pressed ? FamilyStyle.pressScale(0.9) : key.lit ? 1.12 : 1
    Behavior on scale { NumberAnimation { duration: FamilyStyle.feedbackDuration; easing.type: FamilyStyle.feedbackEasing } }
    Behavior on color { ColorAnimation { duration: FamilyStyle.feedbackDuration } }
    Accessible.role: Accessible.Button
    Accessible.name: key.label
    Accessible.onPressAction: if (key.usable) key.pressed()

    RectangularShadow {
        anchors.fill: parent
        z: -1
        radius: key.radius
        blur: 24 * key.d
        offset.y: 8 * key.d
        color: FamilyStyle.inkOnLight
        opacity: key.lit ? 0.45 : 0
        Behavior on opacity { NumberAnimation { duration: FamilyStyle.feedbackDuration } }
    }
    MaterialSymbol {
        anchors.centerIn: parent
        text: key.glyph
        fill: 1
        iconSize: Math.round((key.bare ? key.glyphSize : key.main ? 28 : 26) * key.d)
        color: key.lit ? FamilyStyle.inkOnLight : key.main && !key.bare ? FamilyStyle.inkOnAccent : FamilyStyle.onMedia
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
