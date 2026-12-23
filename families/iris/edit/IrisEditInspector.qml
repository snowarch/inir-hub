pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common.widgets
import qs.modules.iris.prism.core
import qs.modules.iris.prism.controls
import qs.modules.iris.style
import qs.modules.iris.components
import qs.modules.iris.widgets

// The one page of controls in Edit Mode, laid out as an album's (IrisEditPage), as tall as what it holds. A widget's own stand beside that widget; the desktop's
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
    // url(key): a widget's picture.
    property var pictureOf: null
    readonly property real d: IrisStyle.density
    readonly property real edge: Math.round(16 * root.d)
    readonly property real cardWidth: Math.round(Math.min(384 * root.d, root.width * 0.36))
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

    function focusSearch(): bool { const search = content.item?.actionsItem?.search; if (!search || root.widget) return false; search.focusInput(); return true }
    // Answers whether there was a search to step out of.
    function clearSearch(): bool {
        const search = content.item?.actionsItem?.search
        if (!search || (search.text.length === 0 && !search.typing)) return false
        search.clear()
        return true
    }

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
    readonly property real wantedHeight: content.item?.implicitHeight ?? 0
    // A low screen keeps its room for the controls.
    readonly property real heroHeight: Math.round(Math.max(132 * root.d, Math.min(232 * root.d, root.tallest * 0.32)))
    property real tall: Math.min(root.shownDocked ? root.tallest : root.floor - root.besideY, root.wantedHeight)
    Behavior on tall { enabled: root.shown; NumberAnimation { duration: IrisStyle.duration(220); easing.type: Easing.BezierSpline; easing.bezierCurve: IrisStyle.morphCurve } }
    // From beside its widget to the screen's right and back, in one move.
    property real dock: root.shownDocked ? 1 : 0
    Behavior on dock { enabled: root.shown; NumberAnimation { duration: IrisStyle.duration(280); easing.type: Easing.BezierSpline; easing.bezierCurve: IrisStyle.morphCurve } }
    readonly property real dockX: root.width - root.edge - root.cardWidth
    readonly property real besideX: Math.max(root.edge, Math.min(root.dockX,
        root.onRight ? root.subject.x + root.subject.width + root.gap : root.subject.x - root.gap - root.cardWidth))
    // Its top is set by the widget and the room, never by the page on show: its keys stay put from page to page.
    readonly property real besideY: Math.max(root.edge, Math.min(root.floor - Math.min(root.tallest, 660 * root.d), root.subject.y))
    readonly property real restX: root.besideX + (root.dockX - root.besideX) * root.dock
    readonly property real restY: root.besideY + (root.edge - root.besideY) * root.dock
    // It comes out of the widget, or in from the screen's edge.
    readonly property real away: (1 - Math.min(1, root.p)) * (root.shownDocked ? root.cardWidth + root.edge : (root.onRight ? -1 : 1) * 24 * root.d)
    readonly property rect body: Qt.rect(Math.round(root.restX + root.away), Math.round(root.restY), root.cardWidth, Math.round(root.tall))
    readonly property rect hitRect: root.wanted && root.shown ? root.body : Qt.rect(0, 0, 0, 0)
    readonly property var fieldShapes: root.shown ? [{
        x: root.body.x, y: root.body.y, width: root.body.width, height: root.body.height,
        radius: IrisStyle.radiusSheet, fuse: 0, paints: true, id: "editinspector", joins: "",
        frost: Math.min(1, root.p * 1.4),
        // At the screen's side it stands on the page; beside its widget, over the desktop, it is glass.
        glass: root.shownDocked && DesktopEditStage.card ? "none" : undefined
    }] : []

    Component { id: rowsComponent; IrisSheetRows { outputName: root.outputName } }
    Component {
        id: widgetPage
        IrisEditPage {
            id: album
            readonly property var widget: root.widget
            readonly property var controls: album.bodyItem
            heroHeight: root.heroHeight
            hero: IrisEditHero {
                widget: album.widget
                picture: root.pictureOf ? root.pictureOf(album.widget?.configEntryName ?? "") : ""
                glyph: album.widget?.identityGlyph ?? "widgets"
                screenWidth: root.width
                screenHeight: root.height
            }
            title: album.widget?.displayName ?? ""
            subtitle: album.controls?.designLabel ?? ""
            meta: {
                const widget = album.widget
                if (!widget) return ""
                return [widget.sizeChoices.length > 1 ? widget.sizeLabels[widget.sizeClass] ?? "" : "",
                    Math.round(widget.width) + " × " + Math.round(widget.height),
                    widget.scaleFactor !== 1 ? Math.round(widget.scaleFactor * 100) + "%" : ""].filter(part => part.length > 0).join(" · ")
            }
            toolGlyph: "remove"
            toolName: Translation.tr("Remove from desktop")
            onTool: {
                const widget = album.widget
                root.closed()
                GlobalStates.clearDesktopWidgetSelection()
                widget?.takeAway()
            }
            onClosed: root.closed()
            actions: RowLayout {
                spacing: Math.round(10 * root.d)
                component Round: PrismRound {
                    id: round
                    implicitWidth: Math.round(40 * root.d)
                    glyphSize: Math.round(20 * root.d)
                    HoverHandler { id: over }
                    StyledToolTip { text: round.Accessible.name; extraVisibleCondition: over.hovered }
                }
                Round {
                    readonly property bool plated: album.widget?.showBackground ?? false
                    visible: pages.choices.length < 4
                    enabled_: album.widget?.plateOffered ?? false
                    glyph: plated ? "layers" : "layers_clear"
                    Accessible.name: plated ? Translation.tr("Hide background") : Translation.tr("Show background")
                    onClicked: album.widget.setPlate(!plated)
                }
                PrismChoice {
                    id: pages
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(40 * root.d)
                    choices: album.controls?.pages ?? []
                    current: album.controls?.page ?? "widget"
                    room: Number.POSITIVE_INFINITY
                    onPicked: value => album.widget._quickTab = value
                    Accessible.name: Translation.tr("Quick controls")
                }
                Round {
                    readonly property bool locked: album.widget?.locked ?? false
                    visible: pages.choices.length < 4
                    glyph: locked ? "lock" : "lock_open"
                    lit: locked
                    Accessible.name: locked ? Translation.tr("Unlock") : Translation.tr("Lock")
                    onClicked: album.widget._setOutputValue("locked", !locked)
                }
            }
            body: IrisWidgetControls {
                widget: root.widget
                floating: true
                headless: true
                plateRadius: IrisStyle.radiusTile
                optionRows: rowsComponent
                onPageChanged: album.rewind()
                onCloseRequested: root.closed()
            }
        }
    }
    Component {
        id: optionPage
        IrisEditPage {
            id: sheet
            readonly property var shown: root.shownPage
            heroHeight: Math.round(root.heroHeight * 0.72)
            hero: IrisEditHero {
                glyph: sheet.shown?.glyph ?? "tune"
                at: sheet.shown?.value === "bar" ? Qt.point(0.5, 0) : sheet.shown?.value === "dock" ? Qt.point(0.5, 1) : Qt.point(0.5, 0.4)
                screenWidth: root.width
                screenHeight: root.height
            }
            title: sheet.shown?.label ?? ""
            subtitle: IrisDesign.name
            onShownChanged: { sheet.actionsItem?.search.clear(); sheet.rewind() }
            onClosed: root.closed()
            toolGlyph: "settings"
            toolName: Translation.tr("All settings")
            onTool: {
                DesktopEditHistory.finish()
                GlobalStates.settingsOverlayRequestedKey = sheet.shown?.section ?? ""
                GlobalStates.settingsOverlayOpen = true
            }
            actions: IrisEditSearch {
                readonly property var search: this
                placeholder: Translation.tr("Search settings")
                onTextChanged: sheet.rewind()
            }
            body: IrisEditOptions {
                page: sheet.shown ?? ({})
                asked: sheet.actionsItem?.text ?? ""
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
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: wheel => wheel.accepted = true }
        Loader {
            id: content
            anchors.fill: parent
            sourceComponent: root.widget ? widgetPage : root.shownPage ? optionPage : null
            onLoaded: item.radius = Qt.binding(() => IrisStyle.radiusSheet)
        }
    }
}
