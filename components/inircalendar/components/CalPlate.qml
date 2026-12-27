pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common
import "../state"

Item {
    id: root

    property color color: "transparent"
    property real radius: 0
    property bool lit: false
    default property alias content: host.data

    readonly property var irisP: CalendarStyle.irisPalette
    readonly property string irisPlateStyle: root.irisP ? String(root.irisP.plateStyle ?? "flat") : ""
    readonly property bool hasFill: root.color.a > 0

    // iRiS Synth drop-edge plate (zero Loader overhead per cell)
    Rectangle {
        z: -1
        visible: root.irisPlateStyle === "key" && root.hasFill
        width: root.width
        height: root.height
        y: Math.round(Number(root.irisP?.synthDepthBase ?? 3) * 2 / 3 * CalendarStyle.density)
        radius: root.radius
        color: root.irisP?.synthKeyEdge ?? CalendarStyle.plateEdge
    }

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: CalendarStyle.isAnsi && !root.lit
            && (Qt.colorEqual(root.color, CalendarStyle.formPlate) || Qt.colorEqual(root.color, CalendarStyle.fill))
            ? "transparent"
            : root.color
        border.width: root.hasFill && (CalendarStyle.isIris
            ? CalendarStyle.plateEdge.a > 0
            : !(CalendarStyle.isNihil && root.lit)) ? 1 : 0
        border.color: CalendarStyle.isAnsi && root.lit ? CalendarStyle.accent : CalendarStyle.plateEdge
    }

    // iRiS Gel glossy upper cap
    Rectangle {
        visible: root.irisPlateStyle === "gloss" && root.hasFill
        x: 1
        y: 1
        width: Math.max(0, root.width - 2)
        height: Math.round(root.height * 0.5)
        topLeftRadius: Math.max(0, root.radius - 1)
        topRightRadius: Math.max(0, root.radius - 1)
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(FamilyStyle.onTint, !(CalendarStyle.dark) ? 0.7 : (root.lit ? 0.22 : 0.12)) }
            GradientStop { position: 1; color: Qt.alpha(FamilyStyle.onTint, 0) }
        }
    }

    Item {
        id: host
        anchors.fill: parent
    }
}
