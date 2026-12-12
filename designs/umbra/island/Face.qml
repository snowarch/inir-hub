pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.iris.style
import qs.modules.iris.components
import "../components"

// Umbra's Island face: the hour beside its sphere of light, small, the eclipse over its top. Under the pointer the
// corona opens round the sphere. Only the rest belongs to it: a song rides as the engine's wings, the rest of the
// Island's moments are the engine's.
Item {
    id: root
    property var island: null
    readonly property var modes: ["idle", "clock"]
    readonly property real d: IrisStyle.density
    readonly property real h: root.island?.compactHeight ?? 42
    readonly property real pad: Math.round(Math.max(14 * root.d, root.h * 0.36))
    readonly property real mark: Math.round(root.h * 0.62)
    readonly property real gap: Math.round(Math.max(6, root.h * 0.2))
    readonly property real contentWidth: root.mark + root.gap + clock.implicitWidth + 2 * root.pad

    HoverHandler { id: hover }

    Row {
        anchors.centerIn: parent
        spacing: root.gap
        UmbraOrb {
            anchors.verticalCenter: parent.verticalCenter
            width: root.mark
            height: width
            bloom: hover.hovered ? 0.7 : 0.2
            Behavior on bloom { NumberAnimation { duration: IrisStyle.duration(320); easing.type: Easing.OutCubic } }
        }
        IrisClock {
            id: clock
            anchors.verticalCenter: parent.verticalCenter
            family: IrisStyle.figureFace(pixelSize)
            minorFamily: family
            pixelSize: root.island?.figureSize ?? IrisStyle.typeHeadline
            separatorColor: IrisStyle.textSecondary
        }
    }
}
