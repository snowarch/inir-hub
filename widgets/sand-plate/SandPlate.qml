pragma ComponentBehavior: Bound

// The desktop face: a plate, the sand on it, and the music that shakes it. The graphics card moves every grain
// (shaders/step.frag) and draws them (shaders/draw.frag); this file listens and says how the plate shakes.
import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.shared.background.widgets
import "sand.mjs" as Sand

AbstractBackgroundWidget {
    id: root

    configEntryName: "custom.sand-plate"
    defaultConfig: ({ placementStrategy: "free", widgetScale: 100, widgetOpacity: 100, colorMode: "auto", dim: 0, x: 240, y: 240 })
    widgetSurfaceEnabled: false
    implicitWidth: root.footprintWidth
    implicitHeight: root.footprintHeight

    readonly property bool listening: root.animationsActive && MprisController.isPlaying
    readonly property bool hearing: root.listening && cava.audioSignalActive
    readonly property real grain: 1.5 * root.scaleFactor
    readonly property int columns: Math.max(16, Math.round(root.width / root.grain))
    readonly property int rows: Math.max(16, Math.round(root.height / root.grain))
    onColumnsChanged: resized.restart()
    onRowsChanged: resized.restart()

    // The person's drawing: the sand takes its shape and keeps it, music or not, until it is cleared.
    readonly property string drawing: String(CustomWidgets.getConfigValue("sand-plate", "drawing", "") ?? "")
    property bool drawn: false
    property int job: 0
    property real penWidth: 0.03
    property int settling: 0
    onDrawingChanged: root.plan()
    // Its map is made in the background; the sand is thrown up again when that is ready, so the last stroke gets as much
    // as the first.
    function plan(): void {
        root.job++
        if (root.drawing.length > 0 && !mapper.ready) return // it asks again by itself once it is up
        if (root.drawing.length > 0) mapper.sendMessage({ id: root.job, drawing: root.drawing, columns: root.columns, rows: root.rows })
        else { root.drawn = false; step.fill = 0.24; root.pour() }
    }
    Timer { id: resized; interval: 150; onTriggered: root.plan() }
    WorkerScript {
        id: mapper
        source: "chart.mjs"
        onReadyChanged: if (ready) root.plan()
        onMessage: map => {
            if (map.id !== root.job) return
            step.fill = Math.max(0.24, Math.min(0.8, map.share * 1.03 + 0.06))
            step.quota = Math.min(1, map.share * 1.02 / step.fill)
            root.drawn = true
            if (String(chart.source) === map.picture) root.pour(); else chart.source = map.picture
        }
    }
    readonly property var saved: CustomWidgets.getConfigValue("sand-plate", "saved", []) ?? []
    ownControls: Component {
        DrawingPad {
            saved: root.saved
            onSavedPicked: list => CustomWidgets.setConfigValue("sand-plate", "saved", list)
            drawing: root.drawing
            aspect: root.width / Math.max(1, root.height)
            penWidth: root.penWidth
            onPenPicked: width => root.penWidth = width
            onDrew: text => CustomWidgets.setConfigValue("sand-plate", "drawing", text)
        }
    }

    // The shell's palette is made from the wallpaper. Only the hues are taken: pale ones would leave no contrast.
    readonly property bool matching: root._readConfigKey("wallpaperColors") === true
    function tint(from: color, saturation: real, lightness: real): color {
        return Qt.hsla(Math.max(0, from.hslHue), Math.min(1, from.hslSaturation * 3) * saturation, lightness, 1)
    }

    property int seeding: 4
    property var avg: ({ loud: 0, pitch: 0.52, low: 0, high: 0 })
    property real peak: 20
    property int age: 0

    function pour(): void { root.seeding = 4; pourer.restart(); if (root.drawn) root.settling = 600 }
    function hop(): vector4d {
        const far = (root.drawn ? [1, 1, 1, 2, 5, 17] : [1, 1, 1, 1, 2, 3])[Math.floor(Math.random() * 6)], way = Math.floor(Math.random() * 4)
        const x = way === 1 ? 0 : far, y = way === 0 ? 0 : way === 3 ? -far : far
        return Qt.vector4d(x, y, Math.floor(Math.random() * 2 * far), 0)
    }
    function shapeOf(s: var): vector4d { return Qt.vector4d(s.m, s.n, s.sign, s.zoom) }
    function hear(): void {
        const h = Sand.hear(cava.points, cava.mirrored), a = root.avg
        root.peak = Math.max(12, h.loud, root.peak * 0.998)
        const loud = h.loud / root.peak, slow = 0.012 * loud
        root.avg = { loud: loud, pitch: a.pitch + (h.pitch - a.pitch) * slow * 0.4, low: a.low + (h.low - a.low) * slow * 3, high: a.high + (h.high - a.high) * slow * 3 }
        step.shake = loud * loud
        if (step.blend < 1) step.blend = Math.min(1, step.blend + 0.03)
        // the sand gets time to settle before the plate finds its next shape
        if (++root.age > 260) {
            root.age = 0
            step.plateA = step.plateB
            step.plateB = root.shapeOf(Sand.shape(root.avg))
            step.blend = 0
        }
    }
    function move(): void {
        step.hopA = root.hop(); step.hopB = root.hop()
        step.tick = (step.tick + 1) % 1000
        memory.scheduleUpdate()
    }

    CavaProcess { id: cava; active: root.listening }

    Timer {
        id: pourer
        interval: 16; repeat: true; running: true
        onTriggered: { root.move(); if (--root.seeding <= 0) running = false }
    }
    Timer {
        interval: 16; repeat: true
        running: !pourer.running && (root.hearing || (root.settling > 0 && root.motionActive))
        onTriggered: {
            if (root.hearing) root.hear(); else step.shake = 0
            // a new drawing shakes the plate by itself, softer and softer
            if (root.settling > 0) step.shake = Math.max(step.shake, 0.9 * --root.settling / 600)
            root.move()
        }
    }

    ShaderEffect {
        id: step
        width: root.columns; height: root.rows
        visible: false
        blending: false
        property real seeding: root.seeding > 1 ? 1 : 0
        property real tick: 0
        property real shake: 0
        property real blend: 1
        property vector2d cells: Qt.vector2d(root.columns, root.rows)
        property vector4d hopA: Qt.vector4d(1, 0, 0, 0)
        property vector4d hopB: Qt.vector4d(0, 1, 0, 0)
        property vector4d plateA: Qt.vector4d(2, 5, 1, 1)
        property vector4d plateB: Qt.vector4d(2, 5, 1, 1)
        property real drawn: root.drawn ? 1 : 0
        property real quota: 1
        property real fill: 0.24
        property real corner: plate.corner / root.grain
        property var sand: memory
        property var drawing: chart
        fragmentShader: Qt.resolvedUrl("shaders/step.frag.qsb")
    }
    ShaderEffectSource {
        id: memory
        width: root.columns; height: root.rows
        visible: false
        sourceItem: step
        textureSize: Qt.size(root.columns, root.rows)
        live: false
        recursive: true
        smooth: false
    }
    Image {
        id: chart
        visible: false
        asynchronous: true
        cache: false
        retainWhileLoading: true
        onStatusChanged: if (status === Image.Ready && root.drawn) root.pour()
    }
    ShaderEffect {
        id: plate
        anchors.fill: parent
        property real corner: root.cornerRadiusOverride >= 0 ? root.cornerRadiusOverride : root.widgetCardRadius
        property vector2d cells: step.cells
        property vector2d area: Qt.vector2d(width, height)
        property color plateDark: root.matching ? root.tint(root.widgetAccent, 0.5, 0.07) : "#2b0716" // literal: the plate's own metal
        property color plateLit: root.matching ? root.tint(root.widgetAccent, 0.45, 0.25) : "#86182c" // literal: the plate's own metal
        property color sand0: root.matching ? root.tint(root.widgetAccent3, 0.9, 0.72) : "#ffb820" // literal: the sand's own colours
        property color sand1: root.matching ? root.tint(root.widgetAccent, 0.8, 0.64) : "#f95a30" // literal: the sand's own colours
        property color sand2: root.matching ? root.tint(root.widgetAccent2, 0.35, 0.84) : "#f0448a" // literal: the sand's own colours
        property var sand: memory
        fragmentShader: Qt.resolvedUrl("shaders/draw.frag.qsb")
    }
}
