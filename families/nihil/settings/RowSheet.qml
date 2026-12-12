pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.nihil.style

// A section's rows on the sheet, a hairline between one and the next.
Column {
    id: root
    required property var host
    property var rows: []
    x: NihilStyle.s(4)
    width: (parent?.width ?? 0) - NihilStyle.s(8)

    Repeater {
        model: root.rows.length
        delegate: Column {
            id: line
            required property int index
            width: root.width
            SettingRow {
                width: parent.width
                option: root.rows[line.index]
                host: root.host
            }
            NRule { width: parent.width; visible: line.index + 1 < root.rows.length }
        }
    }
}
