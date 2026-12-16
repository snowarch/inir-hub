pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.silknir.core
import "SilkSegmentRegistry.js" as Registry

// Configurable top bar for SiLKNiR.
// Driven by SilkConfig.topBarAlign and SilkConfig.topSegments (defaults to Utilities, Notifications, Weather, Clock).
SilkBarSurface {
    id: root

    edge: "top"
    align: SilkConfig.topBarAlign
    namespace: "quickshell:silknir-bar-top"
    surfaceIds: Registry.surfaceIdsFor(SilkConfig.topSegments)
    maxWidth: 1120
    barHeight: 540

    rowContent: Component {
        SilkSegmentRow {
            edge: root.edge
            align: root.align
            segmentIds: SilkConfig.topSegments
        }
    }
}
