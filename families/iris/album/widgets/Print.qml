import QtQuick
import qs.modules.iris.style

// One of Album's own widgets: its card, and what the widget says on it. `face` is the family's face for the same widget, whose
// readings and options it draws. Drawn bare (its background off), only the words are left, in the ink the wallpaper asks for.
Item {
    id: root

    property var face: null
    property var tone: IrisTone.now
    property Component backdrop: null
    property Component body: null
    readonly property bool bare: root.face?.clear ?? false
    readonly property color ink: root.bare ? root.face.ink : root.tone.ink
    readonly property color ink2: root.bare ? root.face.inkSecondary : root.tone.ink2
    readonly property color ink3: root.bare ? root.face.inkTertiary : root.tone.ink3
    readonly property color spark: root.bare ? root.face.accent : root.tone.spark
    readonly property color spark2: root.bare ? root.face.accent2 : root.tone.spark2
    readonly property color key: root.bare ? root.face.fill : Qt.alpha(root.tone.ink, root.tone.light ? 0.08 : 0.13) // iris-literal: a mark's empty track on a lit card
    // What the card is made of (Plate).
    readonly property color stock: root.tone.light ? root.tone.card : root.tone.ground
    // Clear of the corner, and the same on every widget, so a desk of them shares its margins.
    readonly property real pad: root.face ? Math.max(root.face.dp(18), Math.round(root.face.radius * 0.72)) : 0
    anchors.fill: parent

    Plate {
        anchors.fill: parent
        visible: root.face !== null && !root.bare && root.face.plated
        radius: root.face?.radius ?? 0
        tone: root.tone
        Loader { anchors.fill: parent; active: root.face !== null && root.backdrop !== null; sourceComponent: root.backdrop }
    }
    // With no card there is no edge to be cut by.
    Loader { anchors.fill: parent; active: root.bare && root.backdrop !== null; sourceComponent: root.backdrop }
    Loader {
        anchors.fill: parent
        anchors.margins: root.pad
        active: root.face !== null
        sourceComponent: root.body
    }
}
