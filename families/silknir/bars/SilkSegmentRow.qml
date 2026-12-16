pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.silknir.core
import "SilkSegmentRegistry.js" as Registry

// Dynamic modular bar row driven by SilkConfig.topSegments / bottomSegments.
// Segments absent from segmentIds are NEVER instantiated (0 memory, 0 timers, 0 service polling).
Item {
    id: root

    required property string edge // "top" | "bottom"
    required property string align // "start" | "center" | "end"
    required property var segmentIds
    property var targetScreen: null
    property var barSurface: null

    readonly property bool isCapsules: SilkConfig.barStyle === "capsules"
    readonly property Item barHitFrame: chromeFrame
    readonly property bool hasVisibleSegments: segRow.implicitWidth > 0
    readonly property var openCapsuleItem: {
        const id = SilkState.openCapsule
        if (!id || id.length === 0) return null
        for (let i = 0; i < segRepeater.count; i++) {
            const slotItem = segRepeater.itemAt(i)
            const seg = slotItem ? slotItem.segmentItem : null
            if (seg && ("surfaceId" in seg) && seg.surfaceId === id)
                return seg
        }
        return null
    }

    implicitWidth: chromeFrame.width
    implicitHeight: chromeFrame.height

    Item {
        id: chromeFrame
        width: segRow.implicitWidth + (root.isCapsules ? 0 : 12)
        height: 36

        SilkBarChrome {
            anchors.fill: parent
            edge: root ? root.edge : "top"
            styleMode: SilkConfig.barStyle
            hovered: Boolean(root && root.barSurface && root.barSurface.pointerWithin(chromeFrame))
            active: Boolean(root && Registry.surfaceIdsFor(root.segmentIds).includes(SilkState.openCapsule))
        }

        Row {
            id: segRow
            anchors.centerIn: parent
            spacing: (root?.isCapsules ?? true) ? 20 : 4

            Repeater {
                id: segRepeater
                model: root ? (root.segmentIds ?? []) : []
                delegate: Item {
                    id: slot
                    required property string modelData
                    required property int index

                    readonly property var spec: Registry.entryFor(slot.modelData)
                    readonly property var segmentItem: segLoader.item
                    // Item.visible is *effective* visibility: it is false whenever this slot is hidden, so the
                    // slot must never gate its own visibility on it (deadlock: child loads under a hidden parent).
                    // While the bar chrome is faded out (dodge), keep the measured width so the reveal strip works.
                    // Guard `root` with optional chaining so teardown during family switching emits zero TypeErrors.
                    readonly property bool childVisible: Boolean(segLoader.item
                        && (segLoader.item.visible || !(root?.barSurface?.chromeVisible ?? true)))
                    readonly property bool showDivider: !(root?.isCapsules ?? true) && slot.index > 0 && slot.childVisible

                    visible: slot.spec !== null
                    implicitWidth: slot.childVisible
                        ? ((segLoader.item?.implicitWidth ?? 0) + (slot.showDivider ? 5 : 0))
                        : 0
                    implicitHeight: 36
                    z: (segLoader.item && segLoader.item.z) ? segLoader.item.z : 1

                    Rectangle {
                        visible: slot.showDivider
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: 1
                        height: 16
                        color: SilkStyle.colorThread
                    }

                    Loader {
                        id: segLoader
                        anchors.left: parent.left
                        anchors.leftMargin: slot.showDivider ? 5 : 0
                        anchors.top: (root?.edge ?? "top") === "top" ? parent.top : undefined
                        anchors.bottom: (root?.edge ?? "top") !== "top" ? parent.bottom : undefined
                        active: root !== null && slot.spec !== null
                        source: slot.spec ? Qt.resolvedUrl(slot.spec.component) : ""

                        Binding {
                            target: segLoader.item
                            property: "edge"
                            value: root ? root.edge : "top"
                            when: root !== null && segLoader.item !== null && ("edge" in segLoader.item)
                        }
                        Binding {
                            target: segLoader.item
                            property: "align"
                            value: root ? root.align : "end"
                            when: root !== null && segLoader.item !== null && ("align" in segLoader.item)
                        }
                        Binding {
                            target: segLoader.item
                            property: "targetScreen"
                            value: root ? root.targetScreen : null
                            when: root !== null && segLoader.item !== null && ("targetScreen" in segLoader.item)
                        }
                        Binding {
                            target: segLoader.item
                            property: "barSurface"
                            value: root ? root.barSurface : null
                            when: root !== null && segLoader.item !== null && ("barSurface" in segLoader.item)
                        }
                    }
                }
            }
        }
    }
}
