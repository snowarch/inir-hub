pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import qs.modules.arawato.style
import qs.modules.arawato.state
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
        const raw = root.segmentIds ? Array.from(root.segmentIds) : []
        const filtered = raw.filter(id => id !== "bat" || Battery.available)
        const overrides = ArawatoStyle.cfg?.bars?.segmentWeights ?? ({})
        return SegmentRegistry.sortByHierarchy(filtered, overrides)
    }
    readonly property int interlockTab: Math.max(6, Math.min(ArawatoStyle.notch, 12))
    spacing: root.isLinkMode ? root.linkSpan : ((ArawatoStyle.shapeMode === "puzzle" || ArawatoStyle.shapeMode === "step") ? -(root.interlockTab - 4) : (ArawatoStyle.shapeMode === "square" && ArawatoStyle.overlap === 9 ? 4 : -ArawatoStyle.overlap))
    Repeater {
        model: root.visibleSegmentIds
        delegate: Segment {
            id: segItem
            required property string modelData
            required property int index
            readonly property int total: root.visibleSegmentIds.length
            readonly property bool isDock: modelData === "dock"
            readonly property var spec: SegmentRegistry.entryFor(modelData)
            segmentId: modelData
            tier: spec.tier ?? "utility"
            label: spec.label
            glyph: spec.glyph ?? ""
            pointSide: root.pointSide
            flatStart: root.pointSide === "right" && index === 0
            flatEnd: root.pointSide === "left" && index === total - 1
            collapsible: !isDock
            collapsed: !isDock && ArawatoState.isSegmentCollapsed(modelData)
            active: (root.barId === "top" ? ArawatoState.topPopupId : ArawatoState.bottomPopupId) === modelData
                && (ArawatoState.popupOutputName === "" || ArawatoState.popupOutputName === root.outputName)
            onCollapseToggled: ArawatoState.toggleSegmentCollapsed(modelData)
            onLabelClicked: ArawatoState.togglePopup(root.barId, modelData, root.outputName)
            Item {
                visible: root.isLinkMode && segItem.index < segItem.total - 1
                x: segItem.width - 3
                y: Math.round(segItem.height * 0.5) - 3
                width: root.linkSpan + 6
                height: 6
                z: 10
                Rectangle { anchors.verticalCenter: parent.verticalCenter; anchors.left: parent.left; anchors.right: parent.right; anchors.leftMargin: 3; anchors.rightMargin: 3; height: 1; color: segItem.active ? ArawatoStyle.crimson : ArawatoStyle.dim }
                Rectangle { anchors.verticalCenter: parent.verticalCenter; anchors.left: parent.left; width: 6; height: 6; radius: 3; color: segItem.active ? ArawatoStyle.crimson : ArawatoStyle.bone; border.width: 1; border.color: ArawatoStyle.crimson }
                Rectangle { anchors.verticalCenter: parent.verticalCenter; anchors.right: parent.right; width: 6; height: 6; radius: 3; color: ArawatoStyle.bone; border.width: 1; border.color: ArawatoStyle.dim }
            }
            Loader {
                active: !segItem.collapsed && segItem.spec.component.length > 0
                source: active ? segItem.spec.component : ""
                onLoaded: {
                    if (item && "outputName" in item)
                        item.outputName = root.outputName
                }
            }
        }
    }
}

