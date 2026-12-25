import QtQuick
import qs.modules.common

// Options that belong together, on a ground of their own.
Rectangle {
    id: root

    default property alias options: list.data
    readonly property real pad: Math.round(16 * FamilyStyle.density)

    width: parent?.width ?? 0
    height: list.height + root.pad * 2
    radius: FamilyStyle.radiusCard
    color: FamilyStyle.fillQuiet

    Column {
        id: list
        x: root.pad
        y: root.pad
        width: parent.width - root.pad * 2
        spacing: Math.round(18 * FamilyStyle.density)
    }
}
