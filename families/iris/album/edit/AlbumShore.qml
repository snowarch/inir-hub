import QtQuick
import qs.modules.iris.style

// The page closing over the ends of a row that goes on past them: its own colour, faded in, where a mask would draw the
// whole row again on every frame of a scroll.
Item {
    id: root

    required property Flickable flick
    property bool horizontal: true
    // Whether it closes over the near end too.
    property bool head: true
    property real reach: Math.round(56 * IrisStyle.density)
    // Shorter over the near end, where a run is led to: what starts there is read whole.
    property real headReach: root.reach
    anchors.fill: parent
    z: 5

    component Bank: Rectangle {
        property bool on: false
        property bool far: false
        x: root.horizontal && far ? root.width - width : 0
        y: !root.horizontal && far ? root.height - height : 0
        readonly property real deep: far ? root.reach : root.headReach
        width: root.horizontal ? deep : root.width
        height: root.horizontal ? root.height : deep
        opacity: on ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: IrisStyle.duration(160); easing.type: IrisStyle.feedbackEasing } }
        gradient: Gradient {
            orientation: root.horizontal ? Gradient.Horizontal : Gradient.Vertical
            GradientStop { position: far ? 1 : 0; color: IrisTone.ground }
            GradientStop { position: far ? 0 : 1; color: Qt.alpha(IrisTone.ground, 0) }
        }
    }
    Bank { on: root.head && (root.horizontal ? !root.flick.atXBeginning : !root.flick.atYBeginning) }
    Bank { far: true; on: root.horizontal ? !root.flick.atXEnd : !root.flick.atYEnd }
}
