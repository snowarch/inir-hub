pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.modules.common
import qs.services
import qs.modules.ii.frame

Variants {
    model: Quickshell.screens

    delegate: Scope {
        id: output
        required property ShellScreen modelData
        readonly property string outputName: modelData?.name ?? ""
        readonly property var bar: MaterialFrame.bars[outputName] ?? null
        readonly property var dock: MaterialFrame.docks[outputName] ?? null
        readonly property bool painting: !GlobalStates.screenLocked && !GlobalStates.widgetEditMode

        function reserve(edge: string): real {
            if (!output.painting) return 0
            return Math.ceil(Math.max(MaterialFrame.reserveSpace ? MaterialFrame.band : 0,
                MaterialFrame.barEdge === edge ? (output.bar?.framedReserve ?? 0) : 0,
                MaterialFrame.dockEdge === edge ? (output.dock?.framedReserve ?? 0) : 0))
        }

        // The frame is mapped before the transparent interactive windows. Its
        // input region is empty, including the rounded joints and screen corners.
        PanelWindow {
            id: frame
            screen: output.modelData
            anchors { top: true; right: true; bottom: true; left: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.namespace: "quickshell:material-frame"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}

            Component.onCompleted: MaterialFrame.register("frames", output.outputName, frame)
            Component.onDestruction: MaterialFrame.unregister("frames", output.outputName, frame)

            readonly property bool nativeBlurActive: output.painting
                && Appearance.useCompositorBlur("bar", Appearance.blurTopology.islandsUnion)
            BackgroundEffect.blurRegion: CompositorService.blurRegions && nativeBlurActive ? nativeRegion : null
            MaterialContourRegion {
                id: nativeRegion
                contour: outline
                enabled: CompositorService.blurRegions && frame.nativeBlurActive
                clipWidth: frame.width
                clipHeight: frame.height
            }
            MaterialFrameContour {
                id: outline
                anchors.fill: parent
                visible: output.painting
                fill: Appearance.glassTint(MaterialFrame.fill, frame.nativeBlurActive)
                glassEdge: frame.nativeBlurActive
                joinRadius: MaterialFrame.join
                capRadius: MaterialFrame.curve
                barBodies: output.bar?.framedBodies ?? []
                corner: MaterialFrame.curve
                topDepth: Math.max(MaterialFrame.band, !MaterialFrame.groupedBar && MaterialFrame.barEdge === "top" ? (output.bar?.framedDepth ?? 0) : 0)
                bottomDepth: Math.max(MaterialFrame.band, !MaterialFrame.groupedBar && MaterialFrame.barEdge === "bottom" ? (output.bar?.framedDepth ?? 0) : 0)
                leftDepth: MaterialFrame.band
                rightDepth: MaterialFrame.band
                dockEdge: MaterialFrame.dockEdge
                dockDepth: output.dock?.framedDepth ?? 0
                dockSpan: output.dock?.framedSpan ?? 0
            }
        }

        // Reservations and painting are independent, just as an unpinned
        // dock may overlay a window without moving it.
        component Reservation: PanelWindow {
            id: stub
            required property string edge
            screen: output.modelData
            color: "transparent"
            implicitWidth: 1
            implicitHeight: 1
            exclusiveZone: output.reserve(stub.edge)
            WlrLayershell.namespace: "quickshell:material-frame-reserve-" + stub.edge
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            anchors {
                top: stub.edge === "top"
                right: stub.edge === "right"
                bottom: stub.edge === "bottom"
                left: stub.edge === "left"
            }
            mask: Region {}
        }

        Reservation { edge: "top" }
        Reservation { edge: "right" }
        Reservation { edge: "bottom" }
        Reservation { edge: "left" }
    }
}
