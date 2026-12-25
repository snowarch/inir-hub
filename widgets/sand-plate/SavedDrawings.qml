pragma ComponentBehavior: Bound

// The drawings a person keeps: a name and Save for the one on the pad, and under it every saved one, to load or delete.
import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.shared.background.widgets
import "sand.mjs" as Sand

WidgetQuickSection {
    id: root

    property string drawing: ""
    property var saved: []
    signal picked(text: string)
    signal changed(saved: var)

    readonly property string wanted: field.text.trim()
    readonly property bool taken: root.saved.some(one => one.name === root.wanted)
    // The one whose delete was pressed once; a second press deletes it.
    property string doubted: ""
    function keep(): void {
        if (root.wanted.length === 0 || root.drawing.length === 0) return
        root.changed(Sand.kept(root.saved, root.wanted, root.drawing))
        field.text = ""
    }

    title: Translation.tr("Saved drawings")

    RowLayout {
        Layout.fillWidth: true
        MaterialTextField {
            id: field
            Layout.fillWidth: true
            implicitWidth: 100
            enableSettingsSearch: false
            enabled: root.drawing.length > 0
            maximumLength: 40
            placeholderText: root.drawing.length > 0 ? Translation.tr("Name this drawing") : Translation.tr("Draw something to save it")
            onAccepted: root.keep()
        }
        WidgetEditAction {
            plate: true
            enabled: root.wanted.length > 0 && root.drawing.length > 0
            iconName: "save"
            label: root.taken ? Translation.tr("Replace") : Translation.tr("Save")
            onClicked: root.keep()
        }
    }
    Repeater {
        model: root.saved
        RowLayout {
            id: row
            required property var modelData
            readonly property bool sure: root.doubted === row.modelData.name
            Layout.fillWidth: true
            WidgetQuickChoice {
                Layout.fillWidth: true
                iconName: "draw"
                label: row.modelData.name
                selected: row.modelData.drawing === root.drawing
                onClicked: { root.doubted = ""; root.picked(row.modelData.drawing) }
            }
            WidgetQuickChoice {
                danger: true
                iconName: "delete"
                label: row.sure ? Translation.tr("Delete?") : ""
                tooltip: Translation.tr("Delete")
                Accessible.name: Translation.tr("Delete") + " " + row.modelData.name
                onClicked: {
                    if (!row.sure) { root.doubted = row.modelData.name; return }
                    root.doubted = ""
                    root.changed(root.saved.filter(one => one.name !== row.modelData.name))
                }
            }
        }
    }
}
