pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components

// One family of shortcuts: what each does on the left, the keys that do it on the right.
Rectangle {
    id: root
    required property var group
    readonly property real d: IrisStyle.density
    readonly property real pad: Math.round(20 * root.d)
    readonly property var glyphs: ({
        "System": "settings_power", "iNiR Shell": "dashboard", "ii Shell": "dashboard", "Window Switcher": "swap_horiz",
        "Region Tools": "screenshot_region", "Applications": "apps", "Window Management": "select_window",
        "Focus": "filter_center_focus", "Move Windows": "open_with", "Workspaces": "workspaces",
        "Screenshots": "screenshot_monitor", "Media": "music_note", "Brightness": "brightness_medium",
        "Layout": "view_quilt", "Resize": "aspect_ratio", "Monitors": "monitor", "Other": "more_horiz"
    })
    height: rows.height + 2 * Math.round(16 * root.d)
    radius: IrisStyle.radiusPlate
    color: IrisStyle.fillQuiet

    Column {
        id: rows
        x: root.pad
        y: Math.round(16 * root.d)
        width: root.width - 2 * root.pad
        Item {
            width: parent.width
            height: Math.round(36 * root.d)
            MaterialSymbol {
                id: mark
                anchors.verticalCenter: parent.verticalCenter
                text: root.glyphs[root.group.name] ?? "keyboard"
                fill: 1
                iconSize: Math.round(20 * root.d)
                color: IrisStyle.accent
            }
            IrisText {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: mark.right
                anchors.leftMargin: Math.round(10 * root.d)
                anchors.right: parent.right
                role: IrisText.Name
                text: Translation.tr(root.group.name)
                font.family: IrisStyle.fontTitle
                font.pixelSize: IrisStyle.typeHeadline
                font.weight: IrisStyle.weight(Font.Bold)
                elide: Text.ElideRight
            }
        }
        Repeater {
            model: root.group.keys
            Item {
                id: row
                required property var modelData
                width: rows.width
                height: Math.max(Math.round(38 * root.d), says.height + Math.round(14 * root.d))
                IrisText {
                    id: says
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - caps.width - Math.round(16 * root.d)
                    text: Translation.trLabel(row.modelData.comment ?? "")
                    color: IrisStyle.textSecondary
                    font.pixelSize: IrisStyle.typeBody
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }
                Row {
                    id: caps
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Math.round(4 * root.d)
                    Repeater {
                        model: [...(row.modelData.mods ?? []), row.modelData.key ?? ""].filter(key => key.length > 0 && key !== "Super_L")
                        IrisKeycap { required property string modelData; key: modelData }
                    }
                }
            }
        }
    }
}
