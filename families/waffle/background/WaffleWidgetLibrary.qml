pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.waffle.looks
import qs.modules.shared.background.widgets
import qs.modules.shared.background.edit

Rectangle {
    id: root
    required property var canvas
    required property string outputName
    signal closeRequested
    radius: Lattice.radiusPanel
    color: Lattice.sheet
    border.width: 1
    border.color: Lattice.strokeSurface
    clip: true
    required property Item ghostLayer
    readonly property bool searching: shelf.searching
    function focusSearch(): void { shelf.openSearch() }
    function escapeSearch(): void { shelf.escapeSearch() }
    WaffleShelfFace { id: face }

    readonly property var legacy: DesktopWidgetRegistry.entriesFor("waffle").filter(entry => {
        const key = root.canvas.legacyKey(entry.key)
        return key && DesktopWidgetLayout.enabled(root.outputName, key)
    })
    readonly property var catalog: DesktopWidgetRegistry.entriesFor("waffle")
        .filter(entry => !root.legacy.some(old => old.key === entry.key))
        .map(entry => face.prepare({
            key: entry.key,
            name: Translation.tr(entry.name),
            english: entry.name,
            glyph: DesktopWidgetRegistry.glyph(entry.key),
            tint: DesktopWidgetRegistry.tint(entry.key),
            category: DesktopWidgetRegistry.categoryOf(entry.key),
            words: entry.key + " " + DesktopWidgetRegistry.keywordsOf(entry.key)
        })).concat(CustomWidgets.ready ? CustomWidgets.widgets.map(entry => face.prepare({
            key: "custom." + entry.id, name: entry.name, english: entry.name,
            glyph: entry.glyph ?? "widgets", tint: Lattice.accent,
            category: DesktopWidgetRegistry.customCategory(entry),
            words: DesktopWidgetRegistry.customWords(entry)
        })) : [])
    readonly property var inspected: DesktopEditStage.inspected?.output === root.outputName ? DesktopEditStage.inspected.widget : null
    onVisibleChanged: {
        DesktopEditStage.setSheetHost(root.outputName, visible)
        if (!visible) {
            GlobalStates.widgetSearchText = ""
            root.inspected?.closeQuickControls()
        }
    }
    Component.onCompleted: DesktopEditStage.setSheetHost(root.outputName, root.visible)
    Component.onDestruction: DesktopEditStage.setSheetHost(root.outputName, false)

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Looks.dp(12)
        spacing: Looks.dp(10)
        RowLayout {
            Layout.fillWidth: true
            spacing: Looks.dp(6)
            LButton {
                visible: root.inspected !== null
                kind: "subtle"
                icon: "arrow-left"
                Accessible.name: Translation.tr("Back")
                onClicked: root.inspected?.closeQuickControls()
            }
            LText {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: root.inspected?.displayName ?? Translation.tr("Widgets")
                kind: "subtitle"
                strong: true
            }
            LButton {
                kind: "subtle"
                icon: "dismiss"
                Accessible.name: Translation.tr("Close")
                onClicked: root.closeRequested()
            }
        }
        LSegmented {
            Layout.fillWidth: true
            visible: root.inspected === null
            options: [
                { value: "widgets", label: "Widgets" },
                { value: "presets", label: "Presets" }
            ]
            current: shelf.page
            onPicked: page => shelf.goTo(page)
        }

        Repeater {
            model: root.inspected === null && shelf.onWidgets ? root.legacy : []
            delegate: LButton {
                required property var modelData
                Layout.fillWidth: true
                text: Translation.tr(modelData.name)
                icon: "dismiss"
                tip: Translation.tr("Remove")
                onClicked: root.canvas.setShown(modelData.key, false)
            }
        }

        WidgetShelf {
            id: shelf
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.inspected === null
            outputName: root.outputName
            ghostLayer: root.ghostLayer
            face: face
            entries: root.visible ? root.catalog : []
        }
        ScrollView {
            id: inspector
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.inspected !== null
            clip: true
            contentWidth: availableWidth
            contentHeight: editor.implicitHeight
            Loader {
                id: editor
                width: inspector.availableWidth
                active: inspector.visible
                sourceComponent: root.inspected?.sheetPages ?? null
            }
            Binding {
                target: editor.item
                property: "availableWidth"
                value: inspector.availableWidth
                when: editor.item !== null
            }
            Binding {
                target: editor.item
                property: "availableHeight"
                value: inspector.availableHeight
                when: editor.item !== null
            }
        }
    }
}
