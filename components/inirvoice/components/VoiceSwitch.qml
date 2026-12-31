pragma ComponentBehavior: Bound

import QtQuick
import "../state"

// 5-family adaptive toggle switch (1:1 twin of PrintSwitch / CalSwitch):
// `[x]` / `[ ]` terminal idiom in ANSi, elastic press-stretch pill track everywhere else!
Item {
    id: root

    property bool checked: false
    property string label: ""
    property bool busy: false
    signal toggled()

    readonly property real d: VoiceStyle.density
    readonly property real inset: Math.round(3.5 * root.d)

    implicitWidth: Math.round(44 * root.d)
    implicitHeight: Math.round(24 * root.d)
    width: implicitWidth
    height: implicitHeight
    opacity: root.enabled && !root.busy ? 1.0 : 0.45

    activeFocusOnTab: true
    Keys.onSpacePressed: if (!root.busy) root.toggled()
    Keys.onReturnPressed: if (!root.busy) root.toggled()
    Accessible.role: Accessible.CheckBox
    Accessible.name: root.label
    Accessible.checked: root.checked

    // ANSi terminal switch idiom: [x] on, [ ] off
    Rectangle {
        visible: VoiceStyle.isAnsi
        anchors.fill: parent
        color: tap.containsMouse ? VoiceStyle.fillHover : "transparent"

        Text {
            anchors.centerIn: parent
            text: root.checked ? "[x]" : "[ ]"
            textFormat: Text.PlainText
            color: root.checked ? VoiceStyle.accent : VoiceStyle.muted
            font.family: VoiceStyle.fontMono
            font.pixelSize: VoiceStyle.typeMeta
            font.weight: root.checked ? Font.Bold : Font.Normal
            renderType: Text.NativeRendering
        }
    }

    Rectangle {
        visible: !VoiceStyle.isAnsi
        anchors.fill: parent
        radius: height / 2
        color: root.checked
            ? VoiceStyle.accentFill
            : (tap.containsMouse ? VoiceStyle.fillHover : VoiceStyle.fillQuiet)
        border.width: root.checked ? 0 : 1
        border.color: VoiceStyle.plateEdge
        Behavior on color { ColorAnimation { duration: VoiceStyle.feedbackDuration } }
    }

    Rectangle {
        visible: !VoiceStyle.isAnsi
        readonly property real knob: Math.max(8, root.height - root.inset * 2)
        readonly property real stretch: tap.pressed ? knob * 1.22 : knob
        x: root.checked ? (root.width - width - root.inset) : root.inset
        y: root.inset
        width: Math.min(root.width - root.inset * 2, stretch)
        height: knob
        radius: height / 2
        color: root.checked ? VoiceStyle.inkOnAccentFill : VoiceStyle.subtext
        Behavior on x { NumberAnimation { duration: VoiceStyle.revealDuration; easing.type: Easing.OutQuint } }
        Behavior on width { NumberAnimation { duration: VoiceStyle.feedbackDuration } }
        Behavior on color { ColorAnimation { duration: VoiceStyle.feedbackDuration } }
    }

    MouseArea {
        id: tap
        anchors.fill: parent
        enabled: root.enabled && !root.busy
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
