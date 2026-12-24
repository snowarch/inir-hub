import QtQuick
import qs.modules.iris.style

// A reading drawn in light: fine marks round a centre, or a column of dots for each hour. The reading burns in the page's
// hue and lights the black round it; by day it is ink on paper. It is one quad, drawn again only when what it says changes.
Item {
    id: root

    property bool columns: false
    property real value: 0
    property var levels: []
    // The column that runs now.
    property int now: -1
    property color tint: IrisTone.spark
    property color hot: IrisTone.ink
    property color rest: Qt.alpha(IrisTone.ink, IrisTone.light ? 0.16 : 0.15) // iris-literal: a mark not reached yet
    // Round: how long a mark is, how thick, how many (0: as many as sit well), every how many a longer one, and the arc.
    property real stroke: 10
    property real weight: Math.max(1.6, Math.min(3, root.stroke * 0.2)) // iris-literal: a mark's hair, by its length
    property int marks: 0
    property int every: 0
    property real start: 0
    property real sweep: 360
    property point centre: Qt.point(root.width / 2, root.height / 2)
    property real radius: Math.min(root.width, root.height) / 2
    // Columns: a dot across, and from one to the next.
    property int count: 24
    property real pitch: root.width / Math.max(1, root.count)
    property real dot: root.pitch * 0.62
    property bool animate: true

    property real shown: Math.max(0, Math.min(1, root.value))
    Behavior on shown { enabled: root.animate && IrisStyle.motionEnabled; NumberAnimation { duration: IrisStyle.duration(620); easing.type: Easing.OutCubic } }
    function ladder(from: int): matrix4x4 {
        const at = i => Math.max(0, Math.min(1, Number(root.levels[from + i]) || 0))
        // Rows here are columns there, so the shader reads them back in order.
        return Qt.matrix4x4(at(0), at(4), at(8), at(12), at(1), at(5), at(9), at(13), at(2), at(6), at(10), at(14), at(3), at(7), at(11), at(15))
    }

    ShaderEffect {
        id: lit
        readonly property real air: Math.round(12 * IrisStyle.density)
        x: -air
        y: -air
        width: root.width + 2 * air
        height: root.height + 2 * air
        blending: true
        fragmentShader: Qt.resolvedUrl("AlbumMeter.frag.qsb")
        readonly property int round: root.marks > 0 ? root.marks : Math.max(12, Math.round(root.radius * root.sweep / 360 * 2 * Math.PI / (root.weight * 2.1)))
        readonly property vector4d box: Qt.vector4d(width, height, air, IrisTone.light ? 1 : 0)
        readonly property vector4d spec: Qt.vector4d(root.columns ? 1 : 0, root.columns ? root.count : round, root.now, IrisTone.shines ? Math.round(5 * IrisStyle.density) : 0)
        readonly property vector4d pose: root.columns ? Qt.vector4d(root.dot / 2, root.pitch, 0, 0)
            : Qt.vector4d(root.centre.x, root.centre.y, root.radius - root.stroke + root.weight / 2, root.radius - root.weight / 2)
        readonly property vector4d turn: Qt.vector4d(root.start * Math.PI / 180, root.sweep * Math.PI / 180, root.weight / 2, root.every)
        readonly property real value: root.shown
        readonly property color lead: root.tint
        readonly property color hot: root.hot
        readonly property color rest: root.rest
        readonly property matrix4x4 levelsA: root.columns ? root.ladder(0) : Qt.matrix4x4()
        readonly property matrix4x4 levelsB: root.columns ? root.ladder(16) : Qt.matrix4x4()
    }
}
