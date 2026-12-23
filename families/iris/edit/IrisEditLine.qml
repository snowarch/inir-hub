pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.shared.background.widgets
import qs.modules.iris.style
import qs.modules.iris.components

// What is at hand under the desktop, on the page itself. At the left the way back and the thing in hand, as the song
// that plays: its cover, its name and its keys; with nothing chosen it is the desktop, and its cover is the picture the
// page takes its colour from: a tap takes it from the next one. In the middle the tools float in the one capsule, the
// search in a round one beside it. At the right Undo, Done and Redo, Done the one solid key.
Item {
    id: root

    property string outputName: ""
    property var pages: []
    property string page: ""
    property var pictureOf: null
    property real edge: 0
    property bool animate: true
    readonly property real d: IrisStyle.density
    readonly property real gap: Math.round(10 * root.d)
    readonly property real inset: Math.round(6 * root.d)
    readonly property real keySide: Math.round(44 * root.d)
    signal toggled(string page)
    signal searchAsked()
    signal accepted()
    signal descended()

    readonly property alias query: field.text
    readonly property alias searchTyping: field.typing
    function focusSearch(): void { field.focusInput() }
    function type(what: string): void { field.type(what) }
    function clearSearch(): void { field.clear() }

    // ── Where each part stands, in this item ──
    readonly property real groupWidth: tabs.implicitWidth + 2 * root.inset + root.gap + root.height
    readonly property rect tabsBody: Qt.rect(Math.round((root.width - root.groupWidth) / 2), 0, tabs.implicitWidth + 2 * root.inset, root.height)
    readonly property rect searchBody: Qt.rect(root.tabsBody.x + root.tabsBody.width + root.gap, 0, Math.round(searchSpring.value), root.height)
    readonly property rect endBody: Qt.rect(root.width - root.edge - acts.width, 0, acts.width, root.height)
    readonly property rect backBody: Qt.rect(root.edge, 0, root.keySide, root.height)
    readonly property real handX: root.edge + root.keySide + Math.round(14 * root.d)
    readonly property real handRoom: root.tabsBody.x - 2 * root.gap - root.handX
    readonly property rect handBody: Qt.rect(root.handX, 0, Math.min(root.handRoom, root.mode === "ask" ? ask.width : hand.width), root.height)
    readonly property var bodies: [root.backBody, root.handBody, root.tabsBody, root.searchBody, root.endBody]

    // Names give way to their glyphs before the tools reach what is at hand.
    readonly property bool bare: (root.width - (fullTabs.implicitWidth + 2 * root.inset + root.gap + root.height)) / 2
        < root.handX + root.gap + 320 * root.d

    // ── The search ──
    readonly property bool searchOpen: root.page === "widgets" && (field.typing || field.text.length > 0)
    IrisSpring { id: searchSpring; surface: "panels"; intent: "auto"; epsilon: 0.2; animate: root.animate
        to: root.searchOpen ? Math.min(300 * root.d, root.endBody.x - 2 * root.gap - root.searchBody.x) : root.height }

    // ── What is at hand ──
    readonly property var widget: DesktopEditStage.chosen?.output === root.outputName ? DesktopEditStage.chosen.widget : null
    readonly property string mode: DesktopEditHistory.exitPending ? "ask" : root.widget ? "widget" : "rest"

    component Tab: IrisButton {
        id: tab
        required property var modelData
        property bool bare: false
        implicitWidth: tab.bare ? Math.round(50 * root.d) : Math.max(Math.round(74 * root.d), tabStack.implicitWidth + Math.round(22 * root.d))
        implicitHeight: root.height - 2 * root.inset
        buttonRadius: IrisStyle.capsule(height)
        buttonRadiusPressed: buttonRadius
        readonly property color lit: Qt.tint(IrisTone.glass, Qt.alpha(IrisTone.ink, 0.14))
        colBackground: tab.selected ? tab.lit : Qt.alpha(tab.lit, 0)
        colBackgroundHover: tab.selected ? tab.lit : Qt.alpha(tab.lit, 0.5)
        colBackgroundToggled: colBackground
        colBackgroundToggledHover: colBackgroundHover
        colRipple: "transparent"
        foreground: IrisTone.ink
        Accessible.name: tab.modelData.label
        Column {
            id: tabStack
            anchors.centerIn: parent
            spacing: Math.round(2 * root.d)
            MaterialSymbol {
                anchors.horizontalCenter: parent.horizontalCenter
                text: tab.modelData.glyph
                fill: 1
                iconSize: Math.round(23 * root.d)
                color: IrisTone.ink
            }
            IrisText {
                visible: !tab.bare
                anchors.horizontalCenter: parent.horizontalCenter
                text: tab.modelData.label
                color: IrisTone.ink
                font.pixelSize: IrisStyle.typeFootnote
                font.weight: IrisStyle.weight(tab.selected ? Font.Bold : Font.DemiBold)
            }
        }
        Loader {
            anchors.fill: parent
            active: tab.bare
            sourceComponent: StyledToolTip { text: tab.modelData.label; position: "top"; extraVisibleCondition: tab.buttonHovered }
        }
    }
    // The one material that floats.
    component Capsule: Item {
        id: capsule
        property rect at: Qt.rect(0, 0, 0, 0)
        default property alias content: inner.data
        x: at.x
        width: at.width
        height: root.height
        IrisBodyShadow {
            anchors.fill: parent
            anchors.topMargin: Math.round(6 * root.d)
            radius: height / 2
            blur: Math.round(26 * root.d)
            spread: -Math.round(4 * root.d)
            color: IrisTone.shadow
        }
        Rectangle {
            id: inner
            anchors.fill: parent
            radius: height / 2
            color: IrisTone.glass
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: wheel => wheel.accepted = true }
        }
    }
    component Face: Row {
        property bool shown: false
        x: root.handX
        height: root.height
        opacity: shown ? 1 : 0
        visible: opacity > 0.01
        enabled: shown
        Behavior on opacity { NumberAnimation { duration: IrisStyle.duration(140); easing.type: IrisStyle.feedbackEasing } }
    }
    // A cover, a name and a line under it, all one key.
    component Record: MouseArea {
        id: record
        property alias cover: sleeve
        property string title: ""
        property string line: ""
        property real room: 200 * root.d
        anchors.verticalCenter: parent?.verticalCenter
        width: words.x + words.width
        height: sleeve.height
        hoverEnabled: true
        activeFocusOnTab: visible
        cursorShape: Qt.PointingHandCursor
        Accessible.role: Accessible.Button
        Accessible.onPressAction: record.clicked(null)
        Keys.onReturnPressed: record.clicked(null)
        Keys.onSpacePressed: record.clicked(null)
        IrisBodyShadow {
            anchors.fill: sleeve
            anchors.topMargin: Math.round(4 * root.d)
            radius: sleeve.radius
            blur: Math.round(14 * root.d)
            spread: -Math.round(3 * root.d)
            color: IrisTone.shadow
        }
        IrisCover {
            id: sleeve
            width: Math.round(48 * root.d)
            height: width
            radius: Math.round(10 * root.d) // iris-literal: a small record's sleeve
            scale: record.pressed ? IrisStyle.pressScale(0.94) : 1
            Behavior on scale { NumberAnimation { duration: IrisStyle.duration(140); easing.type: IrisStyle.feedbackEasing } }
        }
        Rectangle {
            anchors.fill: sleeve
            anchors.margins: -3
            visible: record.activeFocus
            radius: sleeve.radius + 3
            color: "transparent"
            border.width: 2
            border.color: IrisTone.ink
        }
        Column {
            id: words
            anchors.verticalCenter: sleeve.verticalCenter
            x: sleeve.width + Math.round(12 * root.d)
            width: Math.min(Math.max(name.implicitWidth, note.implicitWidth), Math.max(0, record.room - x))
            IrisText {
                id: name
                width: parent.width
                text: record.title
                elide: Text.ElideRight
                color: IrisTone.ink
                font.pixelSize: IrisStyle.typeHeadline
                font.weight: IrisStyle.weight(Font.Bold)
            }
            IrisText {
                id: note
                width: parent.width
                visible: text.length > 0
                text: record.line
                elide: Text.ElideRight
                color: IrisTone.ink2
                font.pixelSize: IrisStyle.typeMeta
            }
        }
    }

    IrisEditKey {
        x: root.edge
        anchors.verticalCenter: parent.verticalCenter
        glyph: DesktopEditHistory.exitPending ? "close" : "arrow_back_ios_new"
        Accessible.name: DesktopEditHistory.exitPending ? Translation.tr("Keep editing") : Translation.tr("Back")
        onClicked: DesktopEditHistory.requestClose()
    }

    Face {
        id: rest
        shown: root.mode === "rest"
        spacing: Math.round(4 * root.d)
        Record {
            id: desktop
            room: root.handRoom - 2 * root.keySide - Math.round(24 * root.d)
            title: Translation.tr("Desktop")
            line: IrisTone.source === "song" ? Translation.tr("Colour from the song")
                : IrisTone.source === "accent" ? Translation.tr("Colour from the accent") : Translation.tr("Colour from the wallpaper")
            cover.bleeds: true
            cover.source: IrisTone.source === "accent" ? "" : IrisTone.art
            cover.glyph: "palette"
            Accessible.name: desktop.title + ", " + desktop.line
            onClicked: IrisTone.turn()
            StyledToolTip { text: Translation.tr("Change where the colour comes from"); position: "top"; extraVisibleCondition: desktop.containsMouse }
        }
        Item { width: Math.round(8 * root.d); height: 1 }
        IrisEditKey {
            readonly property bool snaps: Config.options?.background?.widgets?.editGrid?.snap ?? true
            anchors.verticalCenter: parent.verticalCenter
            glyph: "grid_4x4"
            lit: snaps
            glyphSize: Math.round(19 * root.d)
            implicitHeight: Math.round(38 * root.d)
            Accessible.name: Translation.tr("Snap to grid")
            Accessible.checkable: true
            Accessible.checked: snaps
            onClicked: Config.setNestedValue("background.widgets.editGrid.snap", !snaps)
        }
        IrisEditKey {
            anchors.verticalCenter: parent.verticalCenter
            glyph: "settings"
            plain: true
            glyphSize: Math.round(19 * root.d)
            implicitHeight: Math.round(38 * root.d)
            Accessible.name: Translation.tr("Settings")
            onClicked: {
                DesktopEditHistory.finish()
                GlobalStates.settingsOverlayRequestedKey = "desktop"
                GlobalStates.settingsOverlayOpen = true
            }
        }
    }
    Face {
        id: ask
        shown: root.mode === "ask"
        spacing: Math.round(14 * root.d)
        IrisEditKey {
            anchors.verticalCenter: parent.verticalCenter
            words: Translation.tr("Discard changes")
            danger: true
            onClicked: DesktopEditHistory.cancel()
        }
        IrisText {
            anchors.verticalCenter: parent.verticalCenter
            text: Translation.tr("Unsaved · Done saves")
            color: IrisTone.ink2
            font.pixelSize: IrisStyle.typeMeta
        }
    }
    // The chosen widget.
    Face {
        id: hand
        // What it shows stays while it leaves.
        property var widget: null
        readonly property bool roomy: root.handRoom >= 400 * root.d
        Connections {
            target: root
            function onWidgetChanged(): void { if (root.widget) hand.widget = root.widget }
        }
        Component.onCompleted: hand.widget = root.widget
        shown: root.mode === "widget"
        spacing: Math.round(4 * root.d)

        Record {
            id: chosen
            room: root.handRoom - handKeys.width - Math.round(16 * root.d)
            title: hand.widget?.displayName ?? ""
            line: {
                const widget = hand.widget
                if (!widget) return ""
                const size = widget.sizeChoices.length > 1 ? widget.sizeLabels[widget.sizeClass] ?? "" : ""
                const design = widget.stacked ? "" : widget.designChoices.find(entry => entry.value === widget.widgetDesign)?.label ?? ""
                return [size, design].filter(part => part.length > 0).join(" · ")
            }
            cover.source: root.pictureOf ? root.pictureOf(hand.widget?.configEntryName ?? "") : ""
            cover.glyph: hand.widget?.identityGlyph ?? "widgets"
            Accessible.name: Translation.tr("Edit") + " " + chosen.title
            onClicked: hand.widget?.openQuickControls("widget")
        }
        Item { width: Math.round(8 * root.d); height: 1 }
        Row {
            id: handKeys
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(4 * root.d)
            component Small: IrisEditKey {
                implicitHeight: Math.round(38 * root.d)
                glyphSize: Math.round(19 * root.d)
                anchors.verticalCenter: parent?.verticalCenter
            }
            IrisSizeKeys { anchors.verticalCenter: parent.verticalCenter; widget: hand.widget }
            Small {
                readonly property bool plated: hand.widget?.showBackground ?? false
                visible: hand.roomy && !(hand.widget?.locked ?? false) && (hand.widget?.plateOffered ?? false)
                plain: true
                glyph: plated ? "layers" : "layers_clear"
                Accessible.name: plated ? Translation.tr("Hide background") : Translation.tr("Show background")
                onClicked: hand.widget.setPlate(!plated)
            }
            Small {
                readonly property bool locked: hand.widget?.locked ?? false
                visible: hand.roomy || locked
                plain: !locked
                lit: locked
                glyph: locked ? "lock" : "lock_open"
                Accessible.name: locked ? Translation.tr("Unlock") : Translation.tr("Lock")
                onClicked: hand.widget._setOutputValue("locked", !locked)
            }
            Small {
                readonly property bool open: hand.widget?.quickControlsOpen ?? false
                lit: open
                glyph: "more_horiz"
                Accessible.name: Translation.tr("Edit")
                onClicked: open ? hand.widget.closeQuickControls() : hand.widget?.openQuickControls("widget")
            }
        }
    }

    Capsule {
        at: root.tabsBody
        Row {
            id: tabs
            x: root.inset
            y: root.inset
            Repeater {
                model: root.pages
                delegate: Tab {
                    bare: root.bare
                    selected: root.page === modelData.value
                    onClicked: root.toggled(modelData.value)
                }
            }
        }
    }
    // The names' full width, whether or not they fit.
    Row {
        id: fullTabs
        visible: false
        Repeater { model: root.pages; delegate: Tab { enabled: false } }
    }

    Capsule {
        at: root.searchBody
        IrisEditSearch {
            id: field
            anchors.fill: parent
            plain: true
            clip: true
            enabled: root.page === "widgets"
            placeholder: root.searchOpen ? Translation.tr("Search widgets") : ""
            onAccepted: root.accepted()
            onDescended: root.descended()
        }
        IrisButton {
            anchors.fill: parent
            anchors.margins: root.inset
            visible: !root.searchOpen
            colBackground: Qt.alpha(IrisTone.key, 0)
            colBackgroundHover: IrisTone.key
            colRipple: "transparent"
            buttonRadius: IrisStyle.capsule(height)
            buttonRadiusPressed: buttonRadius
            Accessible.name: Translation.tr("Search")
            onClicked: root.searchAsked()
            // Over the plate the pointer lays, the same glass the field leads with.
            MaterialSymbol {
                anchors.centerIn: parent
                text: "search"
                iconSize: Math.round(24 * root.d)
                font.weight: IrisStyle.weight(Font.DemiBold)
                color: IrisTone.spark
            }
        }
    }

    Row {
        id: acts
        anchors.right: parent.right
        anchors.rightMargin: root.edge
        height: parent.height
        spacing: root.gap
        IrisEditKey {
            anchors.verticalCenter: parent.verticalCenter
            glyph: "undo"
            enabled: DesktopEditHistory.canUndo
            Accessible.name: Translation.tr("Undo")
            onClicked: DesktopEditHistory.undo()
        }
        IrisEditKey {
            anchors.verticalCenter: parent.verticalCenter
            implicitHeight: Math.round(48 * root.d)
            least: Math.round(150 * root.d)
            glyph: "check"
            words: Translation.tr("Done")
            solid: true
            onClicked: DesktopEditHistory.finish()
        }
        IrisEditKey {
            anchors.verticalCenter: parent.verticalCenter
            glyph: "redo"
            enabled: DesktopEditHistory.canRedo
            Accessible.name: Translation.tr("Redo")
            onClicked: DesktopEditHistory.redo()
        }
    }
    // Said on the page itself, beside the keys it is about.
    IrisText {
        readonly property string said: DesktopEditHistory.exitPending ? "" : DesktopEditHistory.notice
        anchors.right: acts.left
        anchors.rightMargin: Math.round(16 * root.d)
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, Math.max(0, acts.x - root.searchBody.x - root.searchBody.width - Math.round(32 * root.d)))
        visible: said.length > 0 && width > 60 * root.d
        text: said
        elide: Text.ElideRight
        color: IrisTone.ink2
        font.pixelSize: IrisStyle.typeMeta
    }
}
