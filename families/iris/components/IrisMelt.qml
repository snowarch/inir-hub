import QtQuick
import qs.modules.iris.style

// A cover flush with its card, melting into it (IrisMelt.frag): the picture loses its focus and then its colour toward the
// words, as Music lets a sleeve into its page. `ground` is what the card is; drawn again only when the picture changes.
Item {
    id: root
    property string source: ""
    // 0 toward the right, 90 toward the foot.
    property real way: 90
    property real start: 0.45
    property real end: 1
    property color ground: IrisTone.card
    // The longest blur.
    property real reach: 26 * IrisStyle.density
    property real radius: 0
    property real decodeSize: Math.max(root.width, root.height)
    readonly property bool painted: root.sheetItem.painted
    // A picture somebody has decoded already, instead of `source`.
    property Item texture: null
    readonly property Item sheetItem: root.texture ?? cover

    IrisImage {
        id: cover
        anchors.fill: parent
        source: root.texture ? "" : root.source
        decodeWidth: root.decodeSize
        decodeHeight: decodeWidth
        visible: false
        mipmap: false
    }
    ShaderEffectSource {
        id: sheet
        readonly property real ratio: 1.5 // iris-literal: enough for a scaled output, and its mips are the blur's
        anchors.fill: parent
        visible: false
        sourceItem: root.sheetItem
        mipmap: true
        smooth: true
        textureSize: Qt.size(Math.max(2, Math.round(root.width * ratio)), Math.max(2, Math.round(root.height * ratio)))
    }
    ShaderEffect {
        anchors.fill: parent
        visible: root.painted
        blending: true
        readonly property var source: sheet
        readonly property real away: root.way * Math.PI / 180
        readonly property vector4d size: Qt.vector4d(Math.max(1, width), Math.max(1, height), root.reach, sheet.ratio)
        readonly property vector4d leave: Qt.vector4d(Math.cos(away), Math.sin(away), root.start, root.end)
        readonly property color ground: root.ground
        readonly property real corner: Math.min(root.radius, width / 2, height / 2)
        fragmentShader: Qt.resolvedUrl("IrisMelt.frag.qsb")
    }
}
