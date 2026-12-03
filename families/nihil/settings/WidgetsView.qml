pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.services
import qs.modules.common
import qs.modules.shared.background.widgets
import qs.modules.nihil.style
import qs.modules.nihil.edit

// The registry is the source of truth for both the editor and Settings.
NScroller {
    id: root
    required property var host
    property string selected: ""
    property int selectedSection: -1
    onSelectedChanged: { root.host.subsection = -1; root.toTop() }
    readonly property var navigationSections: (root.selected.length ? [] : [{ title: "Look", rows: [true] }]).concat(root.sections)
    readonly property int lookOffset: root.selected.length ? 0 : 1
    readonly property var widgets: DesktopWidgetRegistry.entriesFor(Plugins.active).map(entry => ({
        key: entry.key, label: Translation.tr(entry.name), glyph: DesktopWidgetRegistry.glyph(entry.key)
    })).concat(CustomWidgets.widgets.map(entry => ({
        key: "custom." + entry.id, label: entry.name, glyph: entry.icon || "widgets"
    })))
    readonly property var activeWidget: root.widgets.find(entry => entry.key === root.selected)
    QtObject {
        id: selector
        readonly property var choices: [{ value: "", label: Translation.tr("Every widget") }].concat(root.widgets.map(entry => ({ value: entry.key, label: entry.label })))
        readonly property string value: root.selected
        function write(value: var): void { root.selected = value }
    }
    readonly property var sections: {
        Config.revision
        const rows = root.host.widgetOptions.filter(row => root.host.shown(row))
        if (!root.selected.length) return ["Arranging", "Power saving"].map(group => ({
            title: group, rows: rows.filter(row => !row.widgetSpec.widget && row.section === group && row.widgetSpec.kind !== "action")
        }))
        const options = rows.filter(row => row.widgetSpec.widget === root.selected)
        return [
            { title: Translation.tr("Widget"), rows: options.filter(row => row.widgetSpec.widgetEnable || row.widgetSpec.page === "widget") },
            { title: Translation.tr("Look"), rows: options.filter(row => row.widgetSpec.page === "look") },
            { title: Translation.tr("Arrange"), rows: options.filter(row => row.widgetSpec.page === "arrange") }
        ].filter(section => section.rows.length)
    }
    spacing: NihilStyle.s(20)
    bottomPad: NihilStyle.s(24)

    NButton {
        id: widgetPicker
        width: root.innerWidth
        height: NihilStyle.s(48)
        label: root.activeWidget?.label ?? Translation.tr("Every widget")
        icon: root.activeWidget?.glyph ?? "widgets"
        onClicked: root.host.openMenu(selector, widgetPicker)
        NIcon { anchors.right: parent.right; anchors.rightMargin: NihilStyle.s(16); anchors.verticalCenter: parent.verticalCenter; text: "expand_more" }
    }
    Column {
        width: root.innerWidth
        visible: !root.selected.length && (root.selectedSection < 0 || root.selectedSection === 0)
        spacing: NihilStyle.s(10)
        NText {
            x: NihilStyle.s(18)
            text: Translation.tr("Look")
            font.weight: Font.DemiBold
            color: NihilStyle.text
            font.pixelSize: NihilStyle.s(20)
        }
        Rectangle {
            width: parent.width
            height: lookRows.implicitHeight + NihilStyle.s(20)
            radius: NihilStyle.radiusCard
            color: NihilStyle.fill
            border.width: 1
            border.color: NihilStyle.border
            NihilWidgetStyle {
                id: lookRows
                width: parent.width - NihilStyle.s(40)
                x: NihilStyle.s(20)
                y: NihilStyle.s(10)
                arrange: false
            }
        }
    }
    Repeater {
        model: root.selectedSection < 0 ? root.sections : root.sections.filter((section, index) => index + root.lookOffset === root.selectedSection)
        delegate: Column {
            id: section
            required property var modelData
            width: root.innerWidth
            spacing: NihilStyle.s(10)
            NText {
                x: NihilStyle.s(18)
                text: Translation.tr(section.modelData.title)
                font.weight: Font.DemiBold
                color: NihilStyle.text
                font.pixelSize: NihilStyle.s(20)
            }
            Rectangle {
                width: parent.width
                height: rows.implicitHeight
                radius: NihilStyle.radiusCard
                color: NihilStyle.fill
                border.width: 1
                border.color: NihilStyle.border
                Column {
                    id: rows
                    x: NihilStyle.s(20)
                    width: parent.width - 2 * x
                    Repeater {
                        model: section.modelData.rows
                        delegate: SettingRow {
                            required property var modelData
                            width: rows.width
                            option: modelData
                            host: root.host
                        }
                    }
                }
            }
        }
    }
    NLabel {
        width: root.innerWidth
        visible: root.sections.length === 0
        text: Translation.tr("No options available")
    }
}
