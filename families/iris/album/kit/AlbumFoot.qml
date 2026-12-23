import QtQuick
import qs.modules.common
import qs.services
import qs.modules.iris.style
import qs.modules.iris.frame

// The desktop's foot under Album: the wallpaper runs out into the page along the Dock's edge, under the widgets, so the
// Dock needs no box and the desktop reads as a cover over its page. Arranging, the stage melts the whole picture itself.
Item {
    id: root
    property string output: ""
    readonly property bool wanted: (Config.options?.iris?.dock?.enable ?? true) && !IrisFrame.rail
    readonly property real dockHeight: Math.max(28, Math.min(64, Number(Config.options?.iris?.dock?.iconSize ?? 40))) * IrisStyle.density + 18 * IrisStyle.density
    readonly property bool upright: IrisFrame.vertical(IrisFrame.dockEdge)
    readonly property real tall: Math.round(root.dockHeight * 3.4)
    opacity: root.wanted ? 1 - DesktopEditStage.cardFor(root.output, root.width, root.height).p : 0
    visible: opacity > 0
    AlbumShoreline {
        edge: IrisFrame.dockEdge
        x: IrisFrame.dockEdge === "right" ? parent.width - width : 0
        y: IrisFrame.dockEdge === "bottom" ? parent.height - height : 0
        width: root.upright ? root.tall : parent.width
        height: root.upright ? parent.height : root.tall
    }
}
