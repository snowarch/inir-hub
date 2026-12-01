import QtQuick
import QtQuick.Window
import Quickshell
import qs.modules.common.widgets
import "Glyphs.js" as Glyphs

Item {
    id: root

    property string text: ""
    property real size: NihilStyle.s(20)
    property color color: NihilStyle.text
    property real weight: 1.9

    readonly property string _ink: "rgb(" + Math.round(root.color.r * 255) + "," + Math.round(root.color.g * 255) + ","
        + Math.round(root.color.b * 255) + ")"
    readonly property real _ratio: root.QsWindow.window?.devicePixelRatio ?? (Screen.devicePixelRatio > 0 ? Screen.devicePixelRatio : 1)
    readonly property int _px: Math.max(1, Math.round(root.size * root._ratio))
    readonly property real _side: root._px / root._ratio

    implicitWidth: root._side
    implicitHeight: root._side
    width: root._side
    height: root._side
    opacity: root.text.length > 0 ? root.color.a : 0
    readonly property bool supported: !Glyphs.resolve(root.text).missing

    Image {
        visible: root.supported && root.text.length > 0
        width: root._side
        height: root._side
        x: Math.round((root.width - width) * root._ratio / 2) / root._ratio
        y: Math.round((root.height - height) * root._ratio / 2) / root._ratio
        sourceSize: Qt.size(root._px, root._px)
        source: visible ? Glyphs.url(root.text, root._ink, root.weight, root._px) : ""
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: false
    }
    Loader {
        anchors.centerIn: parent
        active: !root.supported && root.text.length > 0
        sourceComponent: MaterialSymbol {
            nativeFamilyGlyph: false
            iconSize: root._side
            text: root.text
            color: Qt.rgba(root.color.r, root.color.g, root.color.b, 1)
        }
    }
}
