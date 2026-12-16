pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import Quickshell
import Quickshell.Wayland
import qs
import qs.modules.common
import qs.modules.arawato.style
import qs.modules.arawato.popups

Scope {
    id: root

    required property string barId // "top" | "bottom"

    readonly property var barCfg: barId === "top"
        ? ArawatoStyle.cfg?.bars?.top
        : ArawatoStyle.cfg?.bars?.bottom

    readonly property var screensModel: {
        const screens = Quickshell.screens
        const list = ArawatoStyle.cfg?.bars?.screenList ?? []
        if (!list || list.length === 0)
            return screens
        const matched = screens.filter(s => list.includes(s?.name ?? ""))
        return matched.length > 0 ? matched : screens
    }

    Variants {
        model: root.screensModel

        Scope {
            id: screenScope
            required property ShellScreen modelData

            PanelWindow {
                id: barWindow

                readonly property string edge: root.barCfg?.edge ?? root.barId
                readonly property string align: root.barCfg?.align ?? (root.barId === "top" ? "end" : "start")
                readonly property bool reserveSpace: ArawatoStyle.cfg?.bars?.reserveSpace ?? true

                screen: screenScope.modelData
                visible: GlobalStates.barOpen ?? true
                color: "transparent"
                exclusionMode: reserveSpace ? ExclusionMode.Auto : ExclusionMode.Ignore
                implicitHeight: ArawatoStyle.barHeight + ArawatoStyle.barMargin * 2

                WlrLayershell.namespace: `quickshell:arawato-${root.barId}-bar`
                WlrLayershell.layer: WlrLayer.Top
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

                anchors {
                    top: barWindow.edge === "top"
                    bottom: barWindow.edge === "bottom"
                    left: true
                    right: true
                }

                Item { id: emptyMask; width: 0; height: 0 }
                mask: Region {
                    item: barWindow.visible ? chain : emptyMask
                }

                SegmentChain {
                    id: chain
                    barId: root.barId
                    outputName: screenScope.modelData?.name ?? ""
                    pointSide: root.barId === "top" ? "left" : "right"
                    segmentIds: root.barCfg?.segments ?? (root.barId === "top" ? ["appsStuff", "workspaces", "mainMenu"] : ["bat", "ram", "music", "notes", "hour", "dock"])

                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: barWindow.align === "start" ? parent.left : undefined
                    anchors.horizontalCenter: barWindow.align === "center" ? parent.horizontalCenter : undefined
                    anchors.right: barWindow.align === "end" ? parent.right : undefined
                    anchors.leftMargin: ArawatoStyle.barMargin
                    anchors.rightMargin: ArawatoStyle.barMargin
                }
            }

            ArawatoDockedPopup {
                modelData: screenScope.modelData
                barId: root.barId
                barWindow: barWindow
                barChain: chain
                barEdge: barWindow.edge
                barAlign: barWindow.align
                anchorSegment: chain.activeSegmentItem
            }
        }
    }
}
