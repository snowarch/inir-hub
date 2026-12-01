pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common
import qs.modules.nihil.style

Item {
    id: root
    required property string pageId
    required property string glyph
    readonly property color ink: NihilStyle.pictureInk
    readonly property color light: NihilStyle.highlightTint
    readonly property var barEdge: Config.options?.nihil?.panel?.position ?? "left"
    readonly property var dockEdge: Config.options?.nihil?.dock?.position ?? "bottom"
    readonly property var layouts: ({
        profiles: [[5,12,42,38,"desktop"],[52,12,42,38,"desktop"],[5,55,42,38,"desktop"],[52,55,42,38,"desktop"]],
        appearance: [[10,16,80,68,"palette"]],
        bar: [[5,9,90,82,""], root.edge(root.barEdge, 5,9,90,82, true)],
        overview: [[6,12,58,76,""],[67,12,27,22,""],[67,39,27,22,""],[67,66,27,22,""]],
        workspaces: [[5,20,27,60,""],[36,10,28,80,"layers"],[68,20,27,60,""]],
        dock: [[5,8,90,84,""],root.edge(root.dockEdge, 5,8,90,84, true)],
        apps: [[14,13,72,74,"apps"]],
        modules: [[5,13,43,36,"tune"],[53,13,42,36,"calendar"],[5,55,43,36,"music"],[53,55,42,36,"clipboard"]],
        widgets: [[6,10,32,39,"clock"],[43,10,51,39,"pulse"],[6,54,51,36,"calendar"],[62,54,32,36,"sun"]],
        screens: [[5,15,56,65,"desktop"],[66,28,29,42,"desktop"]],
        windows: [[6,10,54,80,""],[65,10,29,37,""],[65,52,29,38,""]],
        input: [[4,25,64,50,"keyboard"],[72,25,24,50,"mouse"]],
        sound: [[9,10,82,80,"volume_up"]],
        power: [[10,14,38,72,"battery_full"],[53,14,37,72,"lock"]],
        wallpaper: [[8,12,84,76,"image"]],
        system: [[9,10,38,39,"gear"],[53,10,38,39,"globe"],[9,55,38,35,"clock"],[53,55,38,35,"download"]],
        about: [[26,9,48,82,"info"]]
    })
    function edge(side: string, x: real, y: real, w: real, h: real, active: bool): var {
        switch (side) {
        case "top": return [x+5,y+5,w-10,9,"",active]
        case "bottom": return [x+5,y+h-14,w-10,9,"",active]
        case "right": return [x+w-12,y+5,7,h-10,"",active]
        default: return [x+5,y+5,7,h-10,"",active]
        }
    }
    Repeater {
        model: root.visible ? (root.layouts[root.pageId] ?? [[25,9,50,82,root.glyph]]) : []
        delegate: Rectangle {
            id: tile
            required property var modelData
            x: Math.round(root.width * modelData[0] / 100)
            y: Math.round(root.height * modelData[1] / 100)
            width: Math.max(1, Math.round(root.width * modelData[2] / 100))
            height: Math.max(1, Math.round(root.height * modelData[3] / 100))
            radius: Math.min(NihilStyle.r(12), width / 2, height / 2)
            color: Qt.alpha(modelData[5] ? root.light : root.ink, modelData[5] ? 0.85 : 0.13)
            border.width: 1
            border.color: Qt.alpha(modelData[5] ? root.light : root.ink, 0.35)
            Row {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.margins: NihilStyle.s(6)
                spacing: NihilStyle.s(3)
                visible: !tile.modelData[5] && !tile.modelData[4] && tile.width > NihilStyle.s(45) && tile.height > NihilStyle.s(26)
                Repeater {
                    model: 3
                    Rectangle {
                        required property int index
                        width: NihilStyle.s(3)
                        height: width
                        radius: width / 2
                        color: Qt.alpha(root.ink, index === 0 ? 0.8 : 0.36)
                    }
                }
            }
            Rectangle {
                anchors.centerIn: parent
                width: Math.round(parent.width * 0.64)
                height: Math.round(parent.height * 0.36)
                radius: NihilStyle.r(5)
                visible: !tile.modelData[5] && !tile.modelData[4] && tile.width > NihilStyle.s(58) && tile.height > NihilStyle.s(42)
                color: Qt.alpha(root.ink, 0.11)
            }
            NIcon {
                anchors.centerIn: parent
                visible: text.length > 0
                text: tile.modelData[4] ?? ""
                size: Math.min(tile.width, tile.height) * 0.52
                color: root.ink
            }
        }
    }
}
