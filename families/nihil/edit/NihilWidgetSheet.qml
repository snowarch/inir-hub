pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.services
import qs.modules.nihil.style

Item {
    id: root

    required property string outputName

    Component.onCompleted: DesktopEditStage.setSheetHost(root.outputName, true)
    Component.onDestruction: DesktopEditStage.setSheetHost(root.outputName, false)

    readonly property var widget: DesktopEditStage.inspected?.output === root.outputName ? DesktopEditStage.inspected.widget : null
    readonly property bool open: root.widget !== null && GlobalStates.widgetEditMode
    readonly property string page: String(root.widget?.quickTab ?? "")
    onPageChanged: scroller.toTop()
    onWidgetChanged: scroller.toTop()

    NScroller {
        id: scroller
        anchors.fill: parent
        sidePad: NihilStyle.s(16)
        topPad: NihilStyle.s(8)
        bottomPad: NihilStyle.s(12)

        Loader {
            id: content
            width: scroller.innerWidth
            active: root.open
            sourceComponent: root.widget?.sheetPages ?? null
        }
        Binding {
            target: content.item
            property: "availableWidth"
            value: scroller.innerWidth
            when: content.item !== null
        }
        Binding {
            target: content.item
            property: "availableHeight"
            value: scroller.height
            when: content.item !== null
        }
    }
}
