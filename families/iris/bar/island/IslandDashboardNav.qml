pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.iris.components
import qs.modules.iris.style

RowLayout {
    id: root
    required property var island
    spacing: Math.round(8 * IrisStyle.density)

    IrisSegmented {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        accessibleName: Translation.tr("Dashboard")
        glyphOnly: width < fitWidth
        options: [
            { value: "desktop", label: "Dashboard", glyph: "space_dashboard" },
            { value: "calendar", label: "Calendar", glyph: "calendar_month" },
            { value: "media", label: "Media", glyph: "queue_music" },
            { value: "vitals", label: "Performance", glyph: "monitoring" },
            { value: "weather", label: "Weather", glyph: "partly_cloudy_day" }
        ]
        current: root.island.effectivePage
        onPicked: value => { root.island.page = value; root.island.pinned = true }
    }
    IrisIconButton {
        materialIcon: "settings"
        Accessible.name: Translation.tr("Settings")
        tooltip: Accessible.name
        onClicked: root.island.openSettingsFrom(root)
    }
}
