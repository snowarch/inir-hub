pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.services

// Material hosts the selected widget's controls inside its edit shelf, not over the desktop card.
Item {
    id: root

    required property string outputName
    readonly property var widget: DesktopEditStage.inspected?.output === root.outputName ? DesktopEditStage.inspected.widget : null
    readonly property bool open: root.widget !== null && GlobalStates.widgetEditMode
    readonly property string page: String(root.widget?.quickTab ?? "")

    Component.onCompleted: DesktopEditStage.setSheetHost(root.outputName, true)
    Component.onDestruction: DesktopEditStage.setSheetHost(root.outputName, false)

    function close(): void { root.widget?.closeQuickControls() }
    onWidgetChanged: scroller.contentY = 0
    onPageChanged: scroller.contentY = 0

    Flickable {
        id: scroller
        anchors.fill: parent
        contentWidth: width
        contentHeight: content.item?.implicitHeight ?? 0
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Loader {
            id: content
            width: scroller.width
            active: root.open
            sourceComponent: root.widget?.sheetPages ?? null
        }
        Binding {
            target: content.item
            property: "availableWidth"
            value: scroller.width
            when: content.item !== null
        }
        Binding {
            target: content.item
            property: "availableHeight"
            value: scroller.height
            when: content.item !== null
        }
        Binding {
            target: content.item
            property: "showCloseButton"
            value: false
            when: content.item !== null
        }
    }
}
