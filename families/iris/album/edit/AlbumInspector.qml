pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.iris.prism.core
import qs.modules.iris.prism.controls
import qs.modules.iris.style
import qs.modules.iris.components
import qs.modules.iris.widgets

// The one page of controls in Edit Mode (AlbumPage): the screen's right side from the top down to the keys, on the same
// ground, while the desktop makes room at its left. What every widget shares stands there beside the gallery and gives
// its place to the widget in hand; the Island's, the Dock's and the Style's own open in that same place.
Item {
    id: root

    property string outputName: ""
    // { value, label, section, only, order } of the option page asked for, or null.
    property var page: null
    // The line the page may not cross.
    property real floor: root.height
    property bool present: true
    readonly property real d: IrisStyle.density
    readonly property real pageWidth: Math.round(Math.min(348 * root.d, root.width * 0.3))
    readonly property real reserve: root.pageWidth + Math.round(12 * root.d)
    signal closed()

    readonly property var inspected: DesktopEditStage.inspected?.output === root.outputName ? DesktopEditStage.inspected.widget : null
    readonly property bool wanted: root.present && (root.inspected !== null || root.page !== null)
    // What it shows stays while it leaves.
    property var widget: null
    property var shownPage: null
    function adopt(): void {
        // Read at the source: from a handler of `page` the bindings made from it are still the old ones.
        if (!root.present || (!root.inspected && root.page === null)) return
        root.widget = root.inspected
        root.shownPage = root.page
    }
    onInspectedChanged: root.adopt()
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
    readonly property real p: Math.min(1, show.value)
    readonly property bool shown: root.p > 0.002
    readonly property rect body: Qt.rect(Math.round(root.width - root.pageWidth * root.p), 0, root.pageWidth, Math.round(root.floor))
    readonly property rect hitRect: root.wanted && root.shown ? root.body : Qt.rect(0, 0, 0, 0)

    Component { id: rowsComponent; AlbumRows { outputName: root.outputName } }
    Component {
        id: widgetPage
        AlbumPage {
            id: album
            readonly property var widget: root.widget
            readonly property var controls: album.bodyItem
            title: album.widget?.displayName ?? ""
            nested: root.shownPage !== null
            backName: Translation.tr(root.shownPage?.title ?? "")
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
                spacing: Math.round(8 * root.d)
                AlbumKey {
                    implicitHeight: Math.round(32 * root.d)
                    readonly property bool plated: album.widget?.showBackground ?? false
                    visible: pages.choices.length < 4
                    enabled: album.widget?.plateOffered ?? false
                    glyph: plated ? "layers" : "layers_clear"
                    Accessible.name: plated ? Translation.tr("Hide background") : Translation.tr("Show background")
                    onClicked: album.widget.setPlate(!plated)
                }
                PrismChoice {
                    id: pages
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(32 * root.d)
                    choices: album.controls?.pages ?? []
                    current: album.controls?.page ?? "widget"
                    room: Number.POSITIVE_INFINITY
                    thumbFill: PrismTheme.solid
                    thumbInk: PrismTheme.inkSolid
                    onPicked: value => album.widget._quickTab = value
                    Accessible.name: Translation.tr("Quick controls")
                }
                AlbumKey {
                    implicitHeight: Math.round(32 * root.d)
                    readonly property bool locked: album.widget?.locked ?? false
                    visible: pages.choices.length < 4
                    glyph: locked ? "lock" : "lock_open"
                    lit: locked
                    Accessible.name: locked ? Translation.tr("Unlock") : Translation.tr("Lock")
                    onClicked: album.widget._setOutputValue("locked", !locked)
                }
            }
            body: AlbumWidgetControls {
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
        AlbumPage {
            id: sheet
            readonly property var shown: root.shownPage
            title: Translation.tr(sheet.shown?.title ?? "")
            onShownChanged: { sheet.actionsItem?.search.clear(); sheet.rewind() }
            onClosed: root.closed()
            toolGlyph: "settings"
            toolName: Translation.tr("All settings")
            onTool: {
                DesktopEditHistory.finish()
                GlobalStates.settingsOverlayRequestedKey = sheet.shown?.section ?? ""
                GlobalStates.settingsOverlayOpen = true
            }
            actions: AlbumSearch {
                readonly property var search: this
                implicitHeight: Math.round(34 * root.d)
                placeholder: Translation.tr("Search settings")
                onTextChanged: sheet.rewind()
            }
            body: AlbumOptions {
                page: sheet.shown ?? ({})
                asked: sheet.actionsItem?.text ?? ""
            }
        }
    }

    // The page it stands on: the row's own ground carried up the side, melting out before it reaches the desktop, so
    // words and controls never stand on a picture.
    Rectangle {
        readonly property real melt: Math.round(36 * root.d)
        x: root.body.x - melt
        width: root.body.width + melt
        height: root.body.height
        visible: root.shown
        opacity: root.p
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.alpha(IrisTone.ground, 0) }
            GradientStop { position: 0.1; color: IrisTone.ground }
        }
    }
    Item {
        x: root.body.x
        y: root.body.y
        width: root.body.width
        height: root.body.height
        visible: root.shown
        opacity: IrisStyle.contentAt(root.p)
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: wheel => wheel.accepted = true }
        Loader {
            id: content
            anchors.fill: parent
            sourceComponent: root.widget ? widgetPage : root.shownPage ? optionPage : null
        }
    }
}
