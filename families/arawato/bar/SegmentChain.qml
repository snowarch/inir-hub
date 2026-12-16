pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import qs.modules.arawato.style
import qs.modules.arawato.state
import "../shapes/ShapeGeometry.js" as Geom
import "SegmentRegistry.js" as SegmentRegistry

Row {
    id: root
    required property string barId
    required property string outputName
    property string pointSide: barId === "top" ? "left" : "right"
    property var segmentIds: []

    readonly property bool isLinkMode: ArawatoStyle.shapeMode === "link"
    readonly property int linkSpan: Math.max(14, ArawatoStyle.notch + 4)
    readonly property var visibleSegmentIds: {
        void ArawatoConfig.revision
        const raw = root.segmentIds ? Array.from(root.segmentIds) : []
        return raw.filter(id => id !== "bat" || Battery.available)
    }
    readonly property string activePopupId: root.barId === "top" ? ArawatoState.topPopupId : ArawatoState.bottomPopupId
    readonly property bool popupMatchesOutput: activePopupId.length > 0
        && (ArawatoState.popupOutputName === "" || ArawatoState.popupOutputName === root.outputName)
    readonly property Item activeSegmentItem: {
        if (!popupMatchesOutput)
            return null
        const idx = visibleSegmentIds.indexOf(activePopupId)
        if (idx < 0 || idx >= segRepeater.count)
            return null
        return segRepeater.itemAt(idx)
    }

    spacing: Geom.interlockSpacing(ArawatoStyle.shapeMode, ArawatoStyle.notch, ArawatoStyle.overlap, ArawatoStyle.barHeight)

    Repeater {
        id: segRepeater
        model: root.visibleSegmentIds
        delegate: Item {
            id: segWrap
            required property string modelData
            required property int index
            readonly property int total: root.visibleSegmentIds.length
            readonly property bool isDock: modelData === "dock"
            readonly property var spec: SegmentRegistry.entryFor(modelData)

            implicitWidth: segItem.implicitWidth
            implicitHeight: segItem.implicitHeight
            z: segItem.active ? 6 : (segItem.hovered ? 5 : 1)

            Segment {
                id: segItem
                segmentId: segWrap.modelData
                tier: segWrap.spec.tier ?? "utility"
                label: segWrap.spec.label
                glyph: segWrap.spec.glyph ?? ""
                pointSide: root.pointSide
                flatStart: root.pointSide === "right" && segWrap.index === 0
                flatEnd: root.pointSide === "left" && segWrap.index === segWrap.total - 1
                collapsible: !segWrap.isDock
                collapsed: !segWrap.isDock && ArawatoState.isSegmentCollapsed(segWrap.modelData)
                alertBadge: segWrap.modelData === "mainMenu" && Privacy.anyActive
                    ? [Privacy.micActive ? "●MIC" : "", Privacy.cameraActive ? "●CAM" : "", Privacy.screenSharing ? "●CAST" : ""].filter(Boolean).join(" ")
                    : ""
                active: (root.barId === "top" ? ArawatoState.topPopupId : ArawatoState.bottomPopupId) === segWrap.modelData
                    && (ArawatoState.popupOutputName === "" || ArawatoState.popupOutputName === root.outputName)
                onCollapseToggled: ArawatoState.toggleSegmentCollapsed(segWrap.modelData)
                onLabelClicked: ArawatoState.togglePopup(root.barId, segWrap.modelData, root.outputName)

                Loader {
                    active: !segItem.collapsed && segWrap.spec.component.length > 0
                    source: active ? segWrap.spec.component : ""
                    onLoaded: {
                        if (item && "outputName" in item)
                            item.outputName = root.outputName
                    }
                }
            }

            Item {
                visible: root.isLinkMode && segWrap.index < segWrap.total - 1
                x: segItem.width - 3
                y: Math.round(segItem.height * 0.5) - 3
                width: root.linkSpan + 6
                height: 6
                z: 10

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 3
                    anchors.rightMargin: 3
                    height: 1
                    color: (segItem.active || segItem.hovered) ? ArawatoStyle.crimson : ArawatoStyle.dim
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    width: 6
                    height: 6
                    radius: ArawatoStyle.effectiveCorners > 0 ? 3 : 0
                    color: (segItem.active || segItem.hovered) ? ArawatoStyle.crimson : ArawatoStyle.bone
                    border.width: 1
                    border.color: ArawatoStyle.crimson
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    width: 6
                    height: 6
                    radius: ArawatoStyle.effectiveCorners > 0 ? 3 : 0
                    color: ArawatoStyle.bone
                    border.width: 1
                    border.color: ArawatoStyle.dim
                }
            }
        }
    }
}
