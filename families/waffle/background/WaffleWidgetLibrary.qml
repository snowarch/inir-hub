pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.waffle.looks
import qs.modules.shared.background.widgets

Rectangle {
    id: root
    required property var canvas
    required property string outputName
    signal closeRequested
    radius: Looks.radius.large
    color: Looks.colors.bg0Opaque
    border.width: 1
    border.color: Looks.settings.stroke
    clip: true
    readonly property var catalog: DesktopWidgetRegistry.entriesFor("waffle").map(entry => ({
        key: entry.key, label: Translation.tr(entry.name), words: entry.key + " " + DesktopWidgetRegistry.keywordsOf(entry.key)
    })).concat(CustomWidgets.ready ? CustomWidgets.widgets.map(entry => ({
        key: "custom." + entry.id, label: entry.name, words: DesktopWidgetRegistry.customWords(entry)
    })) : [])
    readonly property var filtered: {
        const needle = search.text.toLocaleLowerCase().trim()
        return root.catalog.filter(entry => (entry.label + " " + entry.words).toLocaleLowerCase().includes(needle))
    }
    readonly property var inspected: DesktopEditStage.inspected?.output === root.outputName ? DesktopEditStage.inspected.widget : null
    onVisibleChanged: if (!visible) { search.text = ""; root.inspected?.closeQuickControls() }
    Component.onCompleted: DesktopEditStage.setSheetHost(root.outputName, true)
    Component.onDestruction: DesktopEditStage.setSheetHost(root.outputName, false)

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Looks.dp(12)
        spacing: Looks.dp(10)
        RowLayout {
            Layout.fillWidth: true
            spacing: Looks.dp(6)
            WButton {
                visible: root.inspected !== null
                icon.name: "arrow-left"
                forceShowIcon: true
                Accessible.name: Translation.tr("Back")
                onClicked: root.inspected?.closeQuickControls()
            }
            WText {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: root.inspected?.displayName ?? Translation.tr("Widgets")
                font.weight: Font.DemiBold
                font.pixelSize: Looks.dp(18)
            }
            WButton {
                icon.name: "dismiss"
                forceShowIcon: true
                Accessible.name: Translation.tr("Close")
                onClicked: root.closeRequested()
            }
        }
        WTextField {
            id: search
            Layout.fillWidth: true
            visible: root.inspected === null
            placeholderText: Translation.tr("Search widgets")
        }
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.inspected === null
            clip: true
            spacing: Looks.dp(3)
            model: root.visible ? root.filtered : []
            ScrollBar.vertical: WScrollBar {}
            delegate: WButton {
                id: tile
                required property var modelData
                readonly property string key: modelData.key
                readonly property bool placed: root.canvas.shown(key, DesktopWidgetRegistry.defaultOn(key))
                readonly property string legacy: root.canvas.legacyKey(key)
                readonly property bool legacyPlaced: legacy !== "" && DesktopWidgetLayout.enabled(root.outputName, legacy)
                width: list.width - Looks.dp(10)
                implicitHeight: Looks.dp(36)
                text: modelData.label
                icon.name: placed || legacyPlaced ? "checkmark" : "add"
                forceShowIcon: true
                colBackground: placed || legacyPlaced ? Looks.settings.tile : "transparent"
                colBackgroundHover: Looks.settings.tileHover
                colBackgroundActive: Looks.settings.tilePressed
                Accessible.checkable: true
                Accessible.checked: placed || legacyPlaced
                onClicked: root.canvas.setShown(key, !placed && !legacyPlaced)
            }
            WText {
                anchors.centerIn: parent
                visible: list.count === 0
                text: Translation.tr("No results")
                color: Qt.alpha(Looks.colors.fg, 0.7)
            }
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
