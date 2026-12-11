pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.common
import qs.modules.iris.prism.core

// Native photograph at rest; the existing texture becomes a localized print
// only on interaction. The card's controls and text are never sampled.
Item {
    id: root
    property url source
    property real reserveBottom: 0
    readonly property alias texture: picture
    readonly property bool ready: picture.status === Image.Ready
    readonly property real coverWidth: Math.max(width,picture.paintedWidth)
    readonly property real coverHeight: Math.max(height,picture.paintedHeight)
    readonly property bool allowed: visible && PrismTheme.motion && Appearance.effectsEnabled && ready
    property point pointer: Qt.point(.5,.5)
    property bool responding: false
    property real presence: allowed && responding ? 1 : 0
    readonly property bool engaged: allowed && presence > .001
    objectName: "prism-editorial-artwork"

    function track(x: real,y: real): void {
        if (!allowed || width <= 0 || height <= 0 || y >= height-reserveBottom) {
            rest()
            return
        }
        pointer=Qt.point(Math.max(0,Math.min(1,x/width)),Math.max(0,Math.min(1,y/height)))
        responding=true
    }
    function rest(): void { responding=false }
    onAllowedChanged: if (!allowed) rest()
    onSourceChanged: rest()
    Behavior on presence {
        enabled: root.allowed
        NumberAnimation { duration: root.responding ? PrismTheme.ms(170) : PrismTheme.ms(350); easing.type: Easing.OutCubic }
    }

    Image {
        id: picture
        anchors.fill: parent
        source: root.source
        sourceSize.width: Math.max(1,Math.round(root.width*1.5))
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        mipmap: true
        visible: !root.engaged
    }

    Loader {
        anchors.fill: parent
        active: root.engaged
        sourceComponent: ShaderEffect {
            objectName: "prism-editorial-dissolve"
            readonly property var picture: root.texture
            readonly property vector4d geometry: Qt.vector4d(width,height,width/Math.max(1,root.coverWidth),height/Math.max(1,root.coverHeight))
            readonly property vector4d interaction: Qt.vector4d(root.pointer.x,root.pointer.y,root.presence,Math.min(PrismTheme.dp(155),Math.max(PrismTheme.dp(46),Math.min(width,height)*.46)))
            fragmentShader: Qt.resolvedUrl("PrismEditorialImage.frag.qsb")
        }
    }

}
