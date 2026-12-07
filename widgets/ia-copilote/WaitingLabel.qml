pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

// What a style shows while the agent has not written yet: "Connecting to the agent…" (or "Thinking…" while
// the model reasons), a light in the accent sweeping across the words. Still when animations are off.
Item {
    id: wait
    required property var w
    property string text: wait.w.copilotService.isReasoning ? Translation.tr("Thinking…") : Translation.tr("Connecting to the agent…")
    property int pixelSize: Math.round(wait.w.typeLabel * wait.w.scaleFactor)
    property string family: wait.w.effectiveFontFamily
    property bool italic: false
    property color ink: wait.w.surfaceInk
    property color glow: wait.w.copilotService.isReasoning ? wait.w.colThinking : wait.w.colAccent
    readonly property bool moving: wait.visible && !wait.w.animationDisabled

    implicitWidth: base.implicitWidth
    implicitHeight: base.implicitHeight

    component Words: StyledText {
        text: wait.text
        font.pixelSize: wait.pixelSize
        font.family: wait.family
        font.italic: wait.italic
        font.weight: Font.Medium
    }

    // The words at rest, quiet.
    Words {
        id: base
        color: ColorUtils.applyAlpha(wait.ink, 0.42)
    }
    // The same words in the accent, seen only where the light passes.
    Words {
        id: lit
        visible: false
        layer.enabled: true
        color: wait.glow
    }
    Item {
        id: beamMask
        visible: false
        layer.enabled: true
        width: base.width
        height: base.height
        Rectangle {
            id: beam
            width: Math.max(Math.round(40 * wait.w.scaleFactor), base.width * 0.45)
            height: parent.height
            x: -beam.width
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: "white" }
                GradientStop { position: 1.0; color: "transparent" }
            }
            NumberAnimation on x {
                running: wait.moving
                from: -beam.width
                to: base.width
                duration: 1600
                loops: Animation.Infinite
                easing.type: Easing.InOutSine
            }
        }
    }
    MultiEffect {
        visible: wait.moving
        anchors.fill: base
        source: lit
        maskEnabled: true
        maskSource: beamMask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }
    // Without the light, the words breathe in the accent instead of standing grey.
    Words {
        visible: !wait.moving
        color: ColorUtils.applyAlpha(wait.glow, 0.75)
    }
}
