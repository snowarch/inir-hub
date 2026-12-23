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

// Arranging the desktop on one output, as an album's page: the desktop is the cover, on a ground of its own colour
// (IrisEditStage); under it float the keys, and a low row of widgets, wallpapers or saved desktops when one is asked for
// (IrisEditDeck); and one page of controls stands beside what it controls (IrisEditInspector). The chosen widget's ring
// and its two keys are drawn here, at true size.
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
        Region { item: backHit }
        Region { item: handHit }
        Region { item: tabsHit }
        Region { item: searchHit }
        Region { item: endHit }
        Region { item: takeHit }
        Region { item: moreHit }
        Region { item: cardHit }
    }
    component Hit: Item {
        property rect at: Qt.rect(0, 0, 0, 0)
        x: at.x
        y: at.y
        width: at.width
        height: at.height
    }
    readonly property rect nowhere: Qt.rect(0, 0, 0, 0)
    Hit { id: deckHit; at: deck.shown ? deck.body : root.nowhere }
    Hit { id: backHit; at: deck.bodies[0] ?? root.nowhere }
    Hit { id: handHit; at: deck.bodies[1] ?? root.nowhere }
    Hit { id: tabsHit; at: deck.bodies[2] ?? root.nowhere }
    Hit { id: searchHit; at: deck.bodies[3] ?? root.nowhere }
    Hit { id: endHit; at: deck.bodies[4] ?? root.nowhere }
    Hit { id: takeHit; at: chosen.item?.takeRect ?? root.nowhere }
    Hit { id: moreHit; at: chosen.item?.moreRect ?? root.nowhere }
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
    // With the desktop left at full size (Settings › Widgets) nothing lays a ground under the keys and the row: they
    // bring their own, melting up into the wallpaper.
    Rectangle {
        id: ground
        readonly property real melt: 90 * IrisStyle.density
        visible: deck.shown && !DesktopEditStage.card
        width: parent.width
        height: deck.groundHeight + ground.melt
        y: parent.height - height
        opacity: deck.grow
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(IrisStyle.pageGround, 0) }
            GradientStop { position: Math.min(1, ground.melt / Math.max(1, ground.height)); color: IrisStyle.pageGround }
        }
    }
    Field.IrisField {
        id: field
        anchors.fill: parent
        framed: false
        compositorAllowed: true
        providesBackdrop: true
        shapes: root.fieldShapes
        tint: IrisStyle.pageGlass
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
        pictureOf: deck.pictureOf
        subject: Qt.rect(chosen.x, chosen.y, chosen.width, chosen.height)
        onClosed: {
            if (inspector.inspected) deck.closeControls()
            else deck.page = ""
        }
    }
    // What is in the hand passes over everything.
    Item { id: hand; anchors.fill: parent; z: 10 }
}
