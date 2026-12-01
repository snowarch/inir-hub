pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.services
import qs.modules.common
import qs.modules.shared.background.widgets
import qs.modules.nihil.style

// The registry is the source of truth for both the editor and Settings.
NScroller {
    id: root
    required property var host
    property string selected: ""
    onSelectedChanged: root.toTop()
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
    QtObject {
        id: designs
        readonly property var choices: DesktopWidgetDesign.spec.choices.map(value => ({
            value: value, label: ({ nihil: "NiHiL", iris: "iRiS", prism: "Prism", material: "Material", instrument: "iNstrument", readout: "Readout" })[value] ?? value
        }))
        readonly property string value: DesktopWidgetDesign.current
        function write(value: var): void { DesktopWidgetDesign.apply(String(value)) }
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

    NGlass {
        width: root.innerWidth
        height: NihilStyle.s(88)
        radius: NihilStyle.radiusCard
        blurred: false
        NIcon {
            id: mark
            x: NihilStyle.s(20)
            anchors.verticalCenter: parent.verticalCenter
            text: "widgets"
            size: NihilStyle.s(32)
            color: NihilStyle.accent
        }
        Column {
            anchors.left: mark.right
            anchors.leftMargin: NihilStyle.s(14)
            anchors.right: edit.left
            anchors.rightMargin: NihilStyle.s(10)
            anchors.verticalCenter: parent.verticalCenter
            NDisplay {
                width: parent.width
                text: Translation.tr("Edit desktop")
                size: NihilStyle.s(20)
                elide: Text.ElideRight
            }
            NLabel { width: parent.width; text: Translation.tr("Drag to place · click to use"); elide: Text.ElideRight }
        }
        NButton {
            id: edit
            anchors.right: parent.right
            anchors.rightMargin: NihilStyle.s(18)
            anchors.verticalCenter: parent.verticalCenter
            icon: "edit"
            label: Translation.tr("Edit")
            highlighted: true
            onClicked: root.host.editWidgets()
        }
    }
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
        visible: !root.selected.length
        spacing: NihilStyle.s(10)
        NText {
            x: NihilStyle.s(18)
            text: Translation.tr("Look")
            font.weight: Font.DemiBold
            color: NihilStyle.textSecondary
            font.pixelSize: NihilStyle.textSmall
        }
        Rectangle {
            width: parent.width
            height: lookRows.implicitHeight + NihilStyle.s(20)
            radius: NihilStyle.radiusCard
            color: NihilStyle.fill
            border.width: 1
            border.color: NihilStyle.border
            Column {
                id: lookRows
                width: parent.width - NihilStyle.s(40)
                x: NihilStyle.s(20)
                y: NihilStyle.s(10)
                spacing: NihilStyle.s(8)
                Item {
                    width: parent.width
                    height: NihilStyle.s(44)
                    NText {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: Translation.tr("Design")
                    }
                    NButton {
                        id: designPicker
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        label: designs.choices.find(choice => choice.value === designs.value)?.label ?? designs.value
                        icon: "expand_more"
                        onClicked: root.host.openMenu(designs, designPicker)
                    }
                }
                NButton {
                    visible: DesktopWidgetDesign.canUndo
                    width: parent.width
                    icon: "undo"
                    label: Translation.tr("Undo")
                    onClicked: DesktopWidgetDesign.undo()
                }
                Repeater {
                    model: [
                        { key: "showBackground", label: "Background" },
                        { key: "showBorder", label: "Outline" },
                        { key: "locked", label: "Lock every widget" }
                    ]
                    delegate: Item {
                        id: option
                        required property var modelData
                        readonly property string stateValue: DesktopWidgetOptions.everyState(modelData.key)
                        visible: stateValue !== ""
                        width: lookRows.width
                        height: NihilStyle.s(44)
                        NText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: Translation.tr(option.modelData.label)
                        }
                        NSwitch {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            on: option.stateValue === "true"
                            name: Translation.tr(option.modelData.label)
                            onToggled: DesktopWidgetOptions.setEvery(option.modelData.key, option.stateValue !== "true")
                        }
                        NLabel {
                            anchors.right: parent.right
                            anchors.rightMargin: NihilStyle.s(60)
                            anchors.verticalCenter: parent.verticalCenter
                            visible: option.stateValue === "mixed"
                            text: Translation.tr("Mixed")
                        }
                    }
                }
            }
        }
    }
    Repeater {
        model: root.sections
        delegate: Column {
            id: section
            required property var modelData
            width: root.innerWidth
            spacing: NihilStyle.s(10)
            NText {
                x: NihilStyle.s(18)
                text: Translation.tr(section.modelData.title)
                font.weight: Font.DemiBold
                color: NihilStyle.textSecondary
                font.pixelSize: NihilStyle.textSmall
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
