import QtQuick
import QtQuick.Window
import Quickshell
import "Glyphs.js" as Glyphs

// One of NiHiL's own glyphs (Glyphs.js), drawn at its window's real pixels in one foreground. It takes a whole number
// of device pixels and shows its picture one to one, unfiltered: a glyph 20.16 px wide, or one at a fractional spot,
// was resampled and drew its thin lines soft.
Item {
    id: root

    property string text: ""
    property real size: NihilStyle.s(20)
    property color color: NihilStyle.text
    property real weight: 2

    readonly property string _ink: "rgb(" + Math.round(root.color.r * 255) + "," + Math.round(root.color.g * 255) + ","
        + Math.round(root.color.b * 255) + ")"
    readonly property real _ratio: root.QsWindow.window?.devicePixelRatio ?? (Screen.devicePixelRatio > 0 ? Screen.devicePixelRatio : 1)
    readonly property int _px: Math.max(1, Math.round(root.size * root._ratio))
    readonly property real _side: root._px / root._ratio

    implicitWidth: root._side
    implicitHeight: root._side
    width: root._side
    height: root._side
    opacity: root.color.a

    Image {
        anchors.fill: parent
        sourceSize: Qt.size(root._px, root._px)
        source: Glyphs.url(root.text, root._ink, root.weight, root._px)
        fillMode: Image.PreserveAspectFit
        smooth: false
    }
}
