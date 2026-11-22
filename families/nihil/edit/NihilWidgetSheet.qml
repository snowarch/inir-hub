pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.services
import qs.modules.common
import qs.modules.nihil.style

// A chosen widget's quick controls while arranging under NiHiL: a sheet of dense glass beside the widget on the card,
// at true size, grown out of the widget's side. Each page keeps the tallest it has shown, so a toggle never shrinks it.
Item {
    id: root

    required property string outputName
    property var card: ({ x: 0, y: 0, s: 1, p: 0 })
    property rect avoidTop: Qt.rect(0, 0, 0, 0)
    property rect avoidBottom: Qt.rect(0, 0, 0, 0)

    Component.onCompleted: DesktopEditStage.setSheetHost(root.outputName, true)
    Component.onDestruction: DesktopEditStage.setSheetHost(root.outputName, false)

    readonly property var widget: DesktopEditStage.inspected?.output === root.outputName ? DesktopEditStage.inspected.widget : null
    property var held: null
    onWidgetChanged: if (root.widget) {
        if (root.held !== root.widget) root.pageHeights = ({})
        root.held = root.widget
    }
    readonly property bool open: root.widget !== null && GlobalStates.widgetEditMode
    property real presentation: root.open ? 1 : 0
    Behavior on presentation { NumberAnimation { duration: NihilStyle.durationMedium; easing.type: Easing.OutCubic } }
    readonly property bool shown: root.presentation > 0.002
    onShownChanged: if (!root.shown && !root.open) root.held = null

    readonly property rect seen: {
        const w = root.held
        if (!w) return Qt.rect(root.width / 2, root.height / 2, 0, 0)
        return Qt.rect(root.card.x + w.x * root.card.s, root.card.y + w.y * root.card.s, w.width * root.card.s, w.height * root.card.s)
    }
    readonly property real pad: NihilStyle.s(14)
    readonly property real gap: NihilStyle.s(16)
    readonly property string page: String(root.held?.quickTab ?? "")
    property var pageHeights: ({})
    readonly property real contentHeight: content.item?.implicitHeight ?? 0
    onContentHeightChanged: if (root.open && root.contentHeight > 0) {
        const seen = Object.assign({}, root.pageHeights)
        seen[root.page] = Math.max(seen[root.page] ?? 0, root.contentHeight)
        root.pageHeights = seen
    }
    readonly property real fullWidth: Math.round((content.item?.resolvedWidth ?? content.item?.implicitWidth ?? 344) + 2 * root.pad)
    readonly property real roomTop: root.avoidTop.height > 0 ? root.avoidTop.y + root.avoidTop.height + root.gap : root.gap
    readonly property real roomBottom: root.avoidBottom.height > 0 ? root.avoidBottom.y - root.gap : root.height - root.gap
    readonly property real fullHeight: Math.min(Math.round(Math.max(root.contentHeight, root.pageHeights[root.page] ?? 0) + 2 * root.pad),
        root.roomBottom - root.roomTop)
    readonly property string side: root.seen.x + root.seen.width + root.gap + root.fullWidth <= root.width - root.gap ? "right"
        : root.seen.x - root.gap - root.fullWidth >= root.gap ? "left" : "over"
    readonly property real restX: root.side === "right" ? root.seen.x + root.seen.width + root.gap
        : root.side === "left" ? root.seen.x - root.gap - root.fullWidth
        : Math.max(root.gap, Math.min(root.width - root.gap - root.fullWidth, root.seen.x + (root.seen.width - root.fullWidth) / 2))
    readonly property real restY: Math.max(root.roomTop, Math.min(root.roomBottom - root.fullHeight, root.seen.y))
    readonly property real g: Math.max(0, Math.min(1, root.presentation))
    readonly property real slide: (1 - root.g) * NihilStyle.s(14) * (root.side === "left" ? 1 : root.side === "right" ? -1 : 0)
    readonly property rect hitRect: root.shown ? Qt.rect(body.x, body.y, body.width, body.height) : Qt.rect(0, 0, 0, 0)
    readonly property Item bodyItem: body

    NGlass {
        id: body
        x: Math.round(root.restX + root.slide)
        y: Math.round(root.restY)
        width: root.fullWidth
        height: Math.max(0, root.fullHeight)
        visible: root.shown
        opacity: root.g
        scale: 0.96 + 0.04 * root.g
        radius: NihilStyle.radiusCard
        tint: NihilStyle.menuBackground
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
        Flickable {
            id: scroller
            x: root.pad
            y: root.pad
            width: root.fullWidth - 2 * root.pad
            height: root.fullHeight - 2 * root.pad
            contentHeight: content.item?.implicitHeight ?? 0
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            Loader {
                id: content
                width: scroller.width
                active: root.held !== null
                sourceComponent: root.held?.sheetPages ?? null
            }
        }
    }
}
