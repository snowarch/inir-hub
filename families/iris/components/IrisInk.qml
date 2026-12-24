import QtQuick
import qs.modules.common
import qs.modules.iris.style

// The one drawing a page of Album allows itself: its subject's glyph, large, in the page's own ink (IrisInk.frag). One ink and
// no light of its own, so a page of them is one hand's work and the only colour near it is what the page is about.
Item {
    id: root
    property string glyph: ""
    property Component art: null
    property color ink: IrisStyle.text
    property color ground: "transparent"
    property real radius: 0
    property point centre: Qt.point(0.5, 0.5)
    // The glyph's em against the box's shorter side.
    property real reach: 0.86
    property real turn: 0
    // How present it is: a mark at rest is let further into the page than the one under the hand.
    property bool awake: true
    // Which way it leaves (degrees, 0 right, 90 down), and from where, in ems from its centre. By default it stays whole.
    property real way: 40
    property bool leaves: false
    readonly property int side: 256
    property real said: root.awake ? 1 : 0.62 // iris-literal: a mark at rest
    Behavior on said { enabled: IrisStyle.motionEnabled; NumberAnimation { duration: IrisStyle.duration(200); easing.type: Easing.OutCubic } }

    Item {
        id: plate
        width: root.side
        height: root.side
        visible: false
        Text {
            anchors.centerIn: parent
            // Never read `visible` here: under an unseen plate it is always false.
            text: root.art === null ? root.glyph : ""
            color: "white"
            // A shape for the shader and never words: drawn once, large.
            renderType: Text.CurveRendering
            font.family: Appearance.font.family.iconMaterial
            font.pixelSize: Math.round(root.side * 0.7)
            font.variableAxes: ({ "FILL": 1, "opsz": 48, "wght": 500 })
        }
        Loader {
            anchors.centerIn: parent
            active: root.art !== null
            width: Math.round(root.side * 0.66)
            height: width
            sourceComponent: root.art
        }
    }
    ShaderEffectSource {
        id: drawn
        width: root.side
        height: root.side
        visible: false
        sourceItem: plate
        mipmap: true
        smooth: true
        textureSize: Qt.size(root.side, root.side)
    }
    ShaderEffect {
        anchors.fill: parent
        blending: true
        readonly property var mask: drawn
        readonly property real away: root.way * Math.PI / 180
        readonly property vector4d box: Qt.vector4d(width, height, Math.min(root.radius, width / 2, height / 2), 0.7)
        readonly property vector4d pose: Qt.vector4d(root.centre.x, root.centre.y, Math.max(1, Math.min(width, height) * root.reach), root.turn)
        readonly property vector4d leave: root.leaves ? Qt.vector4d(Math.cos(away), Math.sin(away), 0.02, 0.62) : Qt.vector4d(1, 0, 8, 9)
        readonly property color head: Qt.alpha(root.ink, root.ink.a * 0.94 * root.said)
        readonly property color foot: Qt.alpha(root.ink, root.ink.a * 0.5 * root.said)
        readonly property color ground: root.ground
        fragmentShader: Qt.resolvedUrl("IrisInk.frag.qsb")
    }
}
