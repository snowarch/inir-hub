import QtQuick
import qs.services
import qs.services.deferred
import qs.modules.common

// A written picture kept as one texture, and what moves in its cells: `motion` and the real picture under the pointer. At
// rest it draws the kept texture and nothing else; moving, it takes fifteen steps a second.
Item {
    id: root

    required property TPicture written
    property string motion: "none"
    property real strength: 1
    property bool running: true
    // The picture moves by itself (a video): it is drawn straight, with nothing over it.
    property bool live: false
    property point eye: Qt.point(0, 0)
    property bool looking: false
    readonly property Item texture: cache

    readonly property var motions: ["none", "rain", "swell", "stars", "sound"]
    readonly property bool moves: root.motion !== "none" && !root.live && Appearance.animationsEnabled
    readonly property bool hears: root.moves && root.running && root.motion === "sound" && !GameMode.visualizersSuppressed
    property int subscription: -1
    onHearsChanged: root.follow()
    Component.onCompleted: root.follow()
    Component.onDestruction: if (root.subscription >= 0) CavaService.unsubscribe(root.subscription)
    function follow(): void {
        if (root.hears && root.subscription < 0) root.subscription = CavaService.subscribe(64)
        else if (!root.hears && root.subscription >= 0) { CavaService.unsubscribe(root.subscription); root.subscription = -1 }
    }
    function listen(): void {
        const points = CavaService.points ?? [], most = Math.max(1, CavaService.normalizationCeiling)
        const at = i => points.length === 0 ? 0 : Math.min(1, (points[Math.min(points.length - 1, Math.floor(i * points.length / 32))] ?? 0) / most)
        for (let i = 0; i < 8; i++) effect["s" + i] = Qt.vector4d(at(i * 4), at(i * 4 + 1), at(i * 4 + 2), at(i * 4 + 3))
    }
    Timer {
        interval: 66
        repeat: true
        running: root.moves && root.running
        onTriggered: { effect.time += 0.066; if (root.motion === "sound") root.listen() }
    }

    ShaderEffectSource {
        id: cache
        anchors.fill: parent
        sourceItem: root.written
        hideSource: !root.live
        visible: !root.live && !effect.visible
        live: !root.live
    }
    ShaderEffect {
        id: effect
        anchors.fill: parent
        visible: !root.live && root.written.ready && (effect.amount > 0 || effect.lens > 1)
        property variant cells: cache
        property variant real: root.written.texture
        // What was moving goes on until it has faded.
        property real kind: 1
        readonly property int asked: root.motions.indexOf(root.motion)
        onAskedChanged: if (effect.asked > 0) effect.kind = effect.asked
        Component.onCompleted: if (effect.asked > 0) effect.kind = effect.asked
        property real amount: root.moves ? root.strength : 0
        Behavior on amount { NumberAnimation { duration: Tui.ms(900) } }
        property real time: 40
        property real lens: root.looking ? Tui.cw * 20 : 0
        Behavior on lens { NumberAnimation { duration: Tui.ms(260); easing.type: Easing.OutCubic } }
        property vector2d box: Qt.vector2d(root.width, root.height)
        property vector2d cell: root.written.cell
        property vector2d eye: Qt.vector2d((Math.floor(root.eye.x / cell.x) + 0.5) * cell.x, (Math.floor(root.eye.y / cell.y) + 0.5) * cell.y)
        property color back: root.written.ground
        property color ink: root.written.ink
        property vector4d s0
        property vector4d s1
        property vector4d s2
        property vector4d s3
        property vector4d s4
        property vector4d s5
        property vector4d s6
        property vector4d s7
        fragmentShader: Qt.resolvedUrl("alive.frag.qsb")
    }
}
