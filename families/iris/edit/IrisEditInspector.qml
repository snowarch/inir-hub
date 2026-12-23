pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components
import qs.modules.iris.widgets

// The one card of controls in Edit Mode, as tall as what it holds. A widget's own stand beside that widget; the desktop's
// (Look, Island, Dock, Style) stand at the screen's right, where the desktop makes room for them, and a widget opened
// meanwhile takes that same place.
Item {
    id: root

    property string outputName: ""
    // { value, label, section, only, order } of the option page asked for, or null.
    property var page: null
    // Where the chosen widget is on screen, and the floor the card may not cross.
    property rect subject: Qt.rect(0, 0, 0, 0)
    property real floor: root.height
    property bool present: true
    readonly property real d: IrisStyle.density
    readonly property real edge: Math.round(16 * root.d)
    readonly property real pad: Math.round(16 * root.d)
    readonly property real cardWidth: Math.round(Math.min(380 * root.d, root.width * 0.36))
    readonly property real reserve: root.cardWidth + root.edge
    signal closed()

    readonly property var inspected: DesktopEditStage.inspected?.output === root.outputName ? DesktopEditStage.inspected.widget : null
    readonly property bool docked: root.page !== null
    readonly property bool wanted: root.present && (root.inspected !== null || root.docked)
    // What it shows stays while it leaves.
    property var widget: null
    property var shownPage: null
    property bool shownDocked: false
    function adopt(): void {
        // Read at the source: from a handler of `page` the bindings made from it are still the old ones.
        const docked = root.page !== null
        if (!root.present || (!root.inspected && !docked)) return
        root.widget = root.inspected
        root.shownPage = root.page
        root.shownDocked = docked
        if (!docked) Qt.callLater(root.chooseSide)
    }
    onInspectedChanged: { if (!root.inspected && root.widget) root.widget = root.docked ? null : root.widget; root.adopt() }
    onPageChanged: root.adopt()
    onWantedChanged: root.adopt()
    Component.onCompleted: root.adopt()

    function focusSearch(): bool { if (!options.item) return false; options.item.focusSearch(); return true }
    function clearSearch(): bool { return options.item?.clearSearch() ?? false }

    IrisSpring { id: show; surface: "panels"; to: root.wanted ? 1 : 0; intent: "auto"; minimum: 0
        onValueChanged: if (show.value <= 0.002 && !root.wanted) { root.widget = null; root.shownPage = null } }
    readonly property real p: show.value
    readonly property bool shown: root.p > 0.002

    // Beside its widget, on the side with room, chosen when it opens: a widget that changes size never throws it across.
    property bool onRight: true
    readonly property real gap: Math.round(16 * root.d)
    readonly property real roomRight: root.width - root.edge - (root.subject.x + root.subject.width + root.gap)
    readonly property real roomLeft: root.subject.x - root.gap - root.edge
    function chooseSide(): void { root.onRight = root.roomRight >= root.cardWidth || root.roomRight >= root.roomLeft }
    readonly property real tallest: Math.max(200, root.floor - root.edge)
    readonly property real wantedHeight: 2 * root.pad + (content.item?.implicitHeight ?? 0)
    property real tall: Math.min(root.tallest, root.wantedHeight)
    Behavior on tall { enabled: root.shown; NumberAnimation { duration: IrisStyle.duration(220); easing.type: Easing.BezierSpline; easing.bezierCurve: IrisStyle.morphCurve } }
    // From beside its widget to the screen's right and back, in one move.
    property real dock: root.shownDocked ? 1 : 0
    Behavior on dock { enabled: root.shown; NumberAnimation { duration: IrisStyle.duration(280); easing.type: Easing.BezierSpline; easing.bezierCurve: IrisStyle.morphCurve } }
    readonly property real dockX: root.width - root.edge - root.cardWidth
    readonly property real besideX: Math.max(root.edge, Math.min(root.dockX,
        root.onRight ? root.subject.x + root.subject.width + root.gap : root.subject.x - root.gap - root.cardWidth))
    readonly property real besideY: Math.max(root.edge, Math.min(root.floor - root.tall, root.subject.y))
    readonly property real restX: root.besideX + (root.dockX - root.besideX) * root.dock
    readonly property real restY: root.besideY + (root.edge - root.besideY) * root.dock
    // It comes out of the widget, or in from the screen's edge.
    readonly property real away: (1 - Math.min(1, root.p)) * (root.shownDocked ? root.cardWidth + root.edge : (root.onRight ? -1 : 1) * 24 * root.d)
    readonly property rect body: Qt.rect(Math.round(root.restX + root.away), Math.round(root.restY), root.cardWidth, Math.round(root.tall))
    readonly property rect hitRect: root.wanted && root.shown ? root.body : Qt.rect(0, 0, 0, 0)
    readonly property var fieldShapes: root.shown ? [{
        x: root.body.x, y: root.body.y, width: root.body.width, height: root.body.height,
        radius: IrisStyle.radiusSheet, fuse: 0, paints: true, id: "editinspector", joins: "",
        frost: Math.min(1, root.p * 1.4)
    }] : []

    Component { id: rowsComponent; IrisSheetRows { outputName: root.outputName } }
    Component {
        id: widgetPage
        IrisWidgetControls {
            widget: root.widget
            floating: true
            plateRadius: IrisStyle.radiusTile
            optionRows: rowsComponent
            onCloseRequested: root.closed()
        }
    }
    Component {
        id: optionPage
        ColumnLayout {
            readonly property alias options: rows
            function focusSearch(): void { rows.focusSearch() }
            function clearSearch(): bool { return rows.clearSearch() }
            spacing: Math.round(12 * root.d)
            RowLayout {
                Layout.fillWidth: true
                IrisText {
                    Layout.fillWidth: true
                    Layout.leftMargin: Math.round(4 * root.d)
                    text: root.shownPage?.label ?? ""
                    elide: Text.ElideRight
                    font.family: IrisStyle.fontTitle
                    font.pixelSize: IrisStyle.typeTitleLarge
                    font.weight: IrisStyle.weight(Font.Bold)
                }
                IrisIconButton {
                    materialIcon: "close"
                    Accessible.name: Translation.tr("Close")
                    onClicked: root.closed()
                }
            }
            IrisEditOptions {
                id: rows
                Layout.fillWidth: true
                Layout.fillHeight: true
                page: root.shownPage ?? ({})
            }
        }
    }

    Item {
        x: root.body.x
        y: root.body.y
        width: root.body.width
        height: root.body.height
        visible: root.shown
        opacity: IrisStyle.contentAt(Math.min(1, root.p))
        clip: true
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: wheel => wheel.accepted = true }
        Loader {
            id: content
            x: root.pad
            y: root.pad
            width: parent.width - 2 * root.pad
            height: parent.height - 2 * root.pad
            sourceComponent: root.widget ? widgetPage : root.shownPage ? optionPage : null
        }
        Item { id: options; readonly property var item: root.widget ? null : content.item }
    }
}
