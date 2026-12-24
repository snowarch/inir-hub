import QtQuick
import qs.modules.iris.style

// Album under the widgets it does not print itself: its card, and its inks for the family's own drawing.
Item {
    id: root
    property var face: null
    readonly property color ink: IrisTone.ink
    readonly property color accent: IrisTone.spark
    readonly property color accent2: IrisTone.spark2
    // Its figures two steps bolder, as Album's own (Figure).
    readonly property int bolder: 200
    anchors.fill: parent
    Plate { anchors.fill: parent; radius: root.face?.radius ?? 0 }
}
