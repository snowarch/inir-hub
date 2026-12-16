pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.silknir.core
import "SilkSegmentRegistry.js" as Registry

// Configurable secondary/bottom bar for SiLKNiR.
// Supports edge ("bottom" | "top"), horizontal alignment and ordered SilkConfig.bottomSegments.
SilkBarSurface {
    id: root

    edge: SilkConfig.bottomBarEdge
    align: SilkConfig.bottomBarAlign
    namespace: "quickshell:silknir-bar-bottom"
    surfaceIds: Registry.surfaceIdsFor(SilkConfig.bottomSegments)
    maxWidth: 1120
    barHeight: 540
    verticalOffset: (SilkConfig.bottomBarEdge === "top"
        && SilkConfig.barTopEnabled
        && SilkConfig.bottomBarAlign === SilkConfig.topBarAlign)
        ? 46 : 0

    rowContent: Component {
        SilkSegmentRow {
            edge: root.edge
            align: root.align
            segmentIds: SilkConfig.bottomSegments
        }
    }
}
