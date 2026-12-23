pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.iris.style
import qs.modules.iris.field as Field
import qs.modules.iris.state

// Arranging the desktop on one output. The desktop itself is the subject, a card nearly as large as the screen; over it,
// one line of keys (IrisEditDeck) that grows into a low row (widgets, wallpapers, saved desktops), and one card of controls beside what it
// controls (IrisEditInspector). The chosen widget's ring and keys are drawn here, at true size.
PanelWindow {
    id: root

    signal gone()

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell:iris-edit"
    WlrLayershell.keyboardFocus: PolkitService.active || IrisState.menusUp > 0 ? WlrKeyboardFocus.None : deck.holdsKeyboard ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors { left: true; right: true; top: true; bottom: true }

    readonly property string outputName: root.screen?.name ?? ""
    readonly property var card: DesktopEditStage.cardFor(root.outputName, root.width, root.height)
    readonly property bool leaving: !GlobalStates.widgetEditMode && !deck.shown
    onLeavingChanged: if (root.leaving) Qt.callLater(root.gone)

    // Only what is drawn: the desktop is worked on around it.
    mask: Region {
        item: deckHit
        Region { item: startHit }
        Region { item: endHit }
        Region { item: keysHit }
        Region { item: cardHit }
    }
    component Hit: Item {
        property rect at: Qt.rect(0, 0, 0, 0)
        x: at.x
        y: at.y
        width: at.width
        height: at.height
    }
    Hit { id: deckHit; at: deck.bodies[0] ?? Qt.rect(0, 0, 0, 0) }
    Hit { id: startHit; at: deck.bodies[1] ?? Qt.rect(0, 0, 0, 0) }
    Hit { id: endHit; at: deck.bodies[2] ?? Qt.rect(0, 0, 0, 0) }
    Hit { id: keysHit; at: chosen.item?.keysRect ?? Qt.rect(0, 0, 0, 0) }
    Hit { id: cardHit; at: inspector.hitRect }

    // The chosen widget's ring, name and keys, and the name of the one under the pointer, over the card at true size.
    component Outfit: Loader {
        id: outfit
        property var entry: null
        readonly property Item widget: outfit.entry?.output === root.outputName ? outfit.entry.widget : null
        active: outfit.widget !== null && GlobalStates.widgetEditMode
        x: root.card.x + (outfit.widget?.x ?? 0) * root.card.s
        y: root.card.y + (outfit.widget?.y ?? 0) * root.card.s
        width: (outfit.widget?.width ?? 0) * root.card.s
        height: (outfit.widget?.height ?? 0) * root.card.s
        sourceComponent: IrisWidgetOutfit {
            overlay: true
            widget: outfit.widget
            width: outfit.width
            height: outfit.height
            x: 0
            y: 0
            room: Qt.rect(0, 0, root.width, deck.floor)
        }
    }
    Outfit {
        entry: DesktopEditStage.pointed?.widget !== DesktopEditStage.chosen?.widget ? DesktopEditStage.pointed : null
    }
    Outfit {
        id: chosen
        entry: DesktopEditStage.chosen
    }

    readonly property var fieldShapes: deck.fieldShapes.concat(inspector.fieldShapes)
    Field.IrisField {
        id: field
        anchors.fill: parent
        framed: false
        compositorAllowed: true
        providesBackdrop: true
        shapes: root.fieldShapes
    }
    Field.IrisBlurRegion {
        window: root
        shapes: root.fieldShapes.filter(shape => field.glassOf(shape) === 2 && !(shape.frost < 0.5))
        windowWidth: root.width
        windowHeight: root.height
    }

    IrisEditDeck {
        id: deck
        anchors.fill: parent
        screenData: root.screen
        ghostLayer: hand
        sideReserve: inspector.reserve
        sideStepBack: () => inspector.clearSearch()
        onSideSearchAsked: inspector.focusSearch()
    }
    IrisEditInspector {
        id: inspector
        anchors.fill: parent
        outputName: root.outputName
        present: deck.present
        page: deck.sidePage
        floor: deck.floor
        subject: Qt.rect(chosen.x, chosen.y, chosen.width, chosen.height)
        onClosed: {
            if (inspector.inspected) deck.closeControls()
            else deck.page = ""
        }
    }
    // What is in the hand passes over everything.
    Item { id: hand; anchors.fill: parent; z: 10 }
}
