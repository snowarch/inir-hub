pragma ComponentBehavior: Bound

// The wallpaper out of focus, with the bars and the clock cut out of it as a lens onto the sharp picture.

import QtQuick
import QtQuick.Effects
import qs.services
import qs.modules.common
import qs.modules.common.widgets

Item {
    id: root

    property var screen: null
    property real d: 1
    property real clockCentre: 0.155
    property real barsShown: 1
    property real calm: 0          // 1: no music, the clock alone and bigger
    property real darker: 0        // 0 to 1: under the lyrics
    property bool listening: false
    property bool rounded: true    // round digits
    property real songShown: 0     // the cover and the lyrics have a clock of their own, small over the cover
    property point songClock: Qt.point(0, 0) // its middle
    readonly property bool ready: wallpaper.ready

    readonly property string output: WallpaperListener.getMonitorName(root.screen)
    readonly property int barCount: 48
    readonly property color mask: "white" // literal: an alpha mask, never seen as a colour

    CavaProcess {
        id: cava
        active: root.listening && root.barsShown > 0
        sampleCount: root.barCount
    }
    // The bass in the middle and the highs at both ends, however cava lays its channels out
    readonly property var heard: {
        const points = cava.points, n = points?.length ?? 0, out = new Array(root.barCount).fill(0)
        if (n === 0) return out
        const ceiling = Math.max(1, cava.normalizationCeiling)
        for (let i = 0; i < root.barCount; i++) {
            const at = (i + 0.5) / root.barCount
            const place = cava.mirrored ? at : Math.abs(at - 0.5) * 2
            out[i] = Math.min(1, (points[Math.min(n - 1, Math.floor(place * n))] ?? 0) / ceiling)
        }
        return out
    }
    // What is drawn glides there with the screen's own frames: values that land between two frames would drop every
    // other one. Up fast, down slower, like the sound itself
    property var levels: root.heard
    FrameAnimation {
        property real since: 0
        running: cava.active
        onTriggered: {
            since += Math.min(0.1, frameTime)
            if (since < 0.008) return // 120 a second is plenty on a faster screen
            const up = 1 - Math.exp(-since / 0.045), down = 1 - Math.exp(-since / 0.11), now = root.levels, to = root.heard
            since = 0
            root.levels = to.map((v, i) => {
                const was = now[i] ?? 0
                return Math.abs(v - was) < 0.001 ? v : was + (v - was) * (v > was ? up : down)
            })
            wash.update() // the lens is off screen: without this the window hears of it one frame late
        }
    }

    // ── The sharp picture ──
    Rectangle {
        id: picture
        anchors.fill: parent
        color: FamilyStyle.surface
        layer.enabled: true
        layer.mipmap: true // shrinks without grain for the blur
        EffectiveWallpaperView {
            id: wallpaper
            anchors.fill: parent
            // No screen given, only its picture: the desktop's live wallpaper rests while a window covers it, this one
            // is in plain sight over that window and has to move
            path: Wallpapers.internalPreviewFor(root.output, Wallpapers.desktopWallpaperPath(root.output))
        }
    }

    // ── What is cut out ──
    Item {
        id: lens // its clocks go by opacity alone: `visible` turned on later is not drawn in a hidden layer
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Repeater {
            model: root.barCount
            Rectangle {
                required property int index
                readonly property real column: root.width / root.barCount
                readonly property real level: root.levels[index] ?? 0
                width: Math.round(column * 0.64)
                height: width + level * (root.height * 0.52 - width)
                x: Math.round(column * index + (column - width) / 2)
                y: (root.height - height) / 2
                radius: width / 2
                color: root.mask
                opacity: root.barsShown
            }
        }
        Text {
            id: time
            text: DateTime.time
            color: root.mask
            opacity: root.rounded ? 0 : 1 - root.songShown
            font.family: FamilyStyle.fontNumbers
            font.weight: FamilyStyle.weight(Font.Bold)
            readonly property int size: Math.round((210 + 90 * root.calm) * root.d) // set at its size: scaled down its edges break
            font.pixelSize: time.size
            font.letterSpacing: -Math.round(time.size * 0.03)
            renderType: Text.CurveRendering
            font.features: ({ "tnum": 1 })
            // Around the middle of its digits, which is not the middle of their line
            readonly property real middle: baselineOffset + ink.tightBoundingRect.y + ink.tightBoundingRect.height / 2
            x: Math.round((root.width - width) / 2 + root.drift.x * root.calm)
            y: Math.round(root.height * root.clockCentre - middle + root.drift.y * root.calm)
            TextMetrics { id: ink; font: time.font; text: "0" }
        }
        // As on a phone's lock screen: round digits, without music bigger and the date over them
        RoundTime {
            id: round
            color: root.mask
            opacity: root.rounded ? 1 - root.songShown : 0
            size: Math.round((215 + 115 * root.calm) * root.d)
            readonly property real digit: roundInk.tightBoundingRect.height
            readonly property real middle: baselineOffset + roundInk.tightBoundingRect.y + round.digit / 2
            x: Math.round((root.width - width) / 2 + root.drift.x * root.calm)
            y: Math.round(root.height * root.clockCentre - round.middle + root.drift.y * root.calm)
            TextMetrics { id: roundInk; font: round.font; text: "0" }
        }
        RoundTime {
            id: little
            color: root.mask
            opacity: root.songShown
            size: Math.round(82 * root.d)
            air: 0.06 // small digits need more
            x: Math.round(root.songClock.x - width / 2)
            y: Math.round(root.songClock.y - baselineOffset - littleInk.tightBoundingRect.y - littleInk.tightBoundingRect.height / 2)
            TextMetrics { id: littleInk; font: little.font; text: "0" }
        }
    }

    // Alone, the clock wanders a little, so nothing marks the panel
    property point drift: Qt.point(0, 0)
    Timer {
        interval: 40000
        repeat: true
        running: root.calm === 1 && root.visible
        onTriggered: root.drift = Qt.point(Math.round((Math.random() * 2 - 1) * 28), Math.round((Math.random() * 2 - 1) * 28))
    }

    // ── The picture out of focus, at half the size ──
    Item {
        id: scene
        anchors.fill: parent
        visible: false
        layer.enabled: true
        ShaderEffectSource {
            id: small
            width: Math.round(root.width / 2)
            height: Math.round(root.height / 2)
            textureSize: Qt.size(width, height)
            sourceItem: picture
            visible: false
        }
        MultiEffect {
            width: small.width
            height: small.height
            transformOrigin: Item.TopLeft
            // A little too big, so the soft edge of the blur stays off the screen
            scale: 2 * 1.12
            x: -root.width * 0.06
            y: -root.height * 0.06
            source: small
            autoPaddingEnabled: false
            blurEnabled: true
            blur: 1
            blurMax: 34
            saturation: 0.15
        }
        Rectangle {
            anchors.fill: parent
            color: FamilyStyle.inkOnLight
            opacity: 0.34 + 0.3 * root.darker
        }
        // A soft shadow lifts the cut-outs off the blur
        ShaderEffectSource {
            id: lensSmall
            width: small.width
            height: small.height
            textureSize: Qt.size(width, height)
            sourceItem: lens
            visible: false
        }
        MultiEffect {
            width: small.width
            height: small.height
            transformOrigin: Item.TopLeft
            scale: 2
            y: 8 * root.d
            source: lensSmall
            autoPaddingEnabled: false
            blurEnabled: true
            blur: 1
            blurMax: 20
            colorization: 1
            colorizationColor: FamilyStyle.inkOnLight
            opacity: 0.5
        }
    }
    MultiEffect {
        anchors.fill: parent
        source: scene
        maskEnabled: true
        maskInverted: true
        maskSource: lens
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
    }
    // A pale wash, so the cut-outs read on a dark picture too
    ShaderEffectSource { id: wash; anchors.fill: parent; sourceItem: lens; opacity: 0.14 + 0.12 * Math.max(root.songShown, root.rounded ? root.calm : 0) }

    Text {
        id: day
        text: DateTime.date
        color: FamilyStyle.onMedia
        opacity: 0.85 * Math.max(0, root.calm * 2 - 1)
        visible: opacity > 0
        font.family: FamilyStyle.fontMain
        font.pixelSize: Math.round((root.rounded ? 38 : 30) * root.d)
        font.weight: FamilyStyle.weight(Font.DemiBold)
        x: Math.round((root.width - width) / 2 + root.drift.x)
        y: root.rounded ? Math.round(round.y + round.middle - round.digit / 2 - 40 * root.d - height)
            : Math.round(root.height * root.clockCentre + ink.tightBoundingRect.height / 2 + 44 * root.d + root.drift.y)
    }
}
