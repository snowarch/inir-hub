pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.shared.background.widgets
import qs.modules.iris.style
import qs.modules.iris.components
import qs.modules.iris.prism.core

// The keys that float under the desktop. In the middle the tools, a glyph over its name, and the search beside them in a
// key of its own that opens into the field. At the left the way back and one capsule for what is at hand: the chosen
// widget as the thing playing (its picture, its name, its sizes, its controls), else the grid and Settings. At the right
// Undo, Done and Redo, Done the one solid key.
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
    signal toggled(string page)
    signal searchAsked()
    signal accepted()
    signal descended()

    readonly property alias query: field.text
    readonly property alias searchTyping: field.typing
    function focusSearch(): void { field.focusInput() }
    function type(what: string): void { field.type(what) }
    function clearSearch(): void { field.clear() }

    // ── Where each body stands, in this item ──
    readonly property rect backBody: Qt.rect(root.edge, 0, root.height, root.height)
    readonly property rect handBody: Qt.rect(root.edge + root.height + root.gap, 0, Math.round(handSpring.value), root.height)
    readonly property real groupWidth: tabs.implicitWidth + 2 * root.inset + root.gap + root.height
    readonly property rect tabsBody: Qt.rect(Math.round((root.width - root.groupWidth) / 2), 0, tabs.implicitWidth + 2 * root.inset, root.height)
    readonly property rect searchBody: Qt.rect(root.tabsBody.x + root.tabsBody.width + root.gap, 0, Math.round(searchSpring.value), root.height)
    readonly property rect endBody: Qt.rect(root.width - root.edge - acts.width, 0, acts.width, root.height)
    // What the glass is drawn for; the keys at the right stand on the page itself.
    readonly property var glassBodies: [root.backBody, root.handBody, root.tabsBody, root.searchBody]
    readonly property var bodies: root.glassBodies.concat([root.endBody])

    // Names give way to their glyphs before the tools reach what is at hand.
    readonly property bool bare: (root.width - (fullTabs.implicitWidth + 2 * root.inset + root.gap + root.height)) / 2
        < root.edge + root.height + 2 * root.gap + 300 * root.d
    readonly property real handRoom: root.tabsBody.x - root.gap - root.handBody.x

    // ── The search ──
    readonly property bool searchOpen: root.page === "widgets" && (field.typing || field.text.length > 0)
    IrisSpring { id: searchSpring; surface: "panels"; intent: "auto"; epsilon: 0.2; animate: root.animate
        to: root.searchOpen ? Math.min(300 * root.d, root.endBody.x - 2 * root.gap - root.searchBody.x) : root.height }

    // ── What is at hand ──
    readonly property var widget: DesktopEditStage.chosen?.output === root.outputName ? DesktopEditStage.chosen.widget : null
    readonly property string mode: DesktopEditHistory.exitPending ? "ask" : root.widget ? "widget" : "rest"
    IrisSpring { id: handSpring; surface: "panels"; intent: "auto"; epsilon: 0.2; animate: root.animate
        to: root.mode === "ask" ? ask.implicitWidth + 2 * root.inset : root.mode === "widget" ? Math.min(root.handRoom, 430 * root.d) : rest.implicitWidth + 2 * root.inset }

    component Key: IrisIconButton {
        implicitWidth: root.height - 2 * root.inset
        implicitHeight: implicitWidth
        buttonRadius: IrisStyle.capsule(height)
        buttonRadiusPressed: buttonRadius
        iconSize: Math.round(21 * root.d)
        opacity: enabled ? 1 : 0.35
        tooltip: Accessible.name
        tooltipPosition: "top"
    }
    component Tab: IrisButton {
        id: tab
        required property var modelData
        property bool bare: false
        implicitWidth: tab.bare ? Math.round(50 * root.d) : Math.max(Math.round(74 * root.d), tabStack.implicitWidth + Math.round(20 * root.d))
        implicitHeight: root.height - 2 * root.inset
        buttonRadius: IrisStyle.capsule(height)
        buttonRadiusPressed: buttonRadius
        quiet: true
        colBackground: tab.selected ? IrisStyle.fill : "transparent"
        colBackgroundHover: tab.selected ? IrisStyle.fill : IrisStyle.fillQuiet
        colBackgroundToggled: colBackground
        colBackgroundToggledHover: colBackgroundHover
        foreground: tab.selected ? IrisStyle.accent : IrisStyle.text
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
                color: tab.foreground
            }
            IrisText {
                visible: !tab.bare
                anchors.horizontalCenter: parent.horizontalCenter
                text: tab.modelData.label
                color: tab.foreground
                font.pixelSize: IrisStyle.typeFootnote
                font.weight: IrisStyle.weight(Font.DemiBold)
            }
        }
        Loader {
            anchors.fill: parent
            active: tab.bare
            sourceComponent: StyledToolTip { text: tab.modelData.label; position: "top"; extraVisibleCondition: tab.buttonHovered }
        }
    }
    component Face: Row {
        property bool shown: false
        y: root.inset
        height: root.height - 2 * root.inset
        opacity: shown ? 1 : 0
        visible: opacity > 0.01
        enabled: shown
        Behavior on opacity { NumberAnimation { duration: IrisStyle.duration(140); easing.type: IrisStyle.feedbackEasing } }
    }
    component Act: Key {
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: Math.round(46 * root.d)
        iconSize: Math.round(20 * root.d)
        colBackground: IrisStyle.fill
        colBackgroundHover: IrisStyle.fillHover
    }
    component Body: Item {
        id: holder
        property rect at: Qt.rect(0, 0, 0, 0)
        x: at.x
        width: at.width
        height: root.height
        clip: true
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: wheel => wheel.accepted = true }
    }

    Body {
        at: root.backBody
        Key {
            x: root.inset
            y: root.inset
            materialIcon: DesktopEditHistory.exitPending ? "close" : "arrow_back_ios_new"
            Accessible.name: DesktopEditHistory.exitPending ? Translation.tr("Keep editing") : Translation.tr("Back")
            onClicked: DesktopEditHistory.requestClose()
        }
    }

    Body {
        at: root.handBody
        Face {
            id: rest
            x: root.inset
            shown: root.mode === "rest"
            Key {
                readonly property bool snaps: Config.options?.background?.widgets?.editGrid?.snap ?? true
                materialIcon: "grid_4x4"
                selected: snaps
                colBackgroundToggled: "transparent"
                colBackgroundToggledHover: IrisStyle.fillQuiet
                foreground: snaps ? IrisStyle.accent : IrisStyle.text
                Accessible.name: Translation.tr("Snap to grid")
                Accessible.checkable: true
                Accessible.checked: snaps
                onClicked: Config.setNestedValue("background.widgets.editGrid.snap", !snaps)
            }
            Key {
                materialIcon: "settings"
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
            x: root.inset
            shown: root.mode === "ask"
            IrisButton {
                implicitHeight: parent.height
                implicitWidth: contentItem.implicitWidth + askName.implicitWidth + Math.round(36 * root.d)
                buttonRadius: IrisStyle.capsule(height)
                buttonRadiusPressed: buttonRadius
                quiet: true
                danger: true
                Accessible.name: askName.text
                onClicked: DesktopEditHistory.cancel()
                IrisText {
                    id: askName
                    anchors.centerIn: parent
                    text: Translation.tr("Discard changes")
                    color: IrisStyle.danger
                    font.pixelSize: IrisStyle.typeBody
                    font.weight: IrisStyle.weight(Font.DemiBold)
                }
            }
        }
        // The chosen widget.
        Item {
            id: hand
            // What it shows stays while it leaves.
            property var shown: null
            readonly property bool up: root.mode === "widget"
            readonly property bool roomy: root.handRoom >= 380 * root.d
            Connections {
                target: root
                function onWidgetChanged(): void { if (root.widget) hand.shown = root.widget }
            }
            Component.onCompleted: hand.shown = root.widget
            width: root.handBody.width
            height: root.height
            opacity: hand.up ? 1 : 0
            visible: opacity > 0.01
            enabled: hand.up
            Behavior on opacity { NumberAnimation { duration: IrisStyle.duration(160); easing.type: IrisStyle.feedbackEasing } }

            MouseArea {
                id: openArea
                width: handKeys.x
                height: parent.height
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                Accessible.role: Accessible.Button
                Accessible.name: Translation.tr("Edit") + " " + handName.text
                Accessible.onPressAction: hand.shown?.openQuickControls("widget")
                onClicked: hand.shown?.openQuickControls("widget")
            }
            IrisCover {
                id: cover
                x: Math.round(10 * root.d)
                y: Math.round((parent.height - height) / 2)
                width: Math.round(42 * root.d)
                height: width
                radius: Math.round(10 * root.d) // iris-literal: a 42 px cover inside a capsule
                source: root.pictureOf ? root.pictureOf(hand.shown?.configEntryName ?? "") : ""
                glyph: hand.shown?.identityGlyph ?? "widgets"
            }
            Column {
                anchors.left: cover.right
                anchors.leftMargin: Math.round(12 * root.d)
                anchors.right: handKeys.left
                anchors.rightMargin: Math.round(8 * root.d)
                anchors.verticalCenter: parent.verticalCenter
                IrisText {
                    id: handName
                    width: parent.width
                    text: hand.shown?.displayName ?? ""
                    elide: Text.ElideRight
                    font.pixelSize: IrisStyle.typeBody
                    font.weight: IrisStyle.weight(Font.DemiBold)
                }
                IrisText {
                    width: parent.width
                    visible: text.length > 0
                    text: {
                        const widget = hand.shown
                        if (!widget) return ""
                        const size = widget.sizeChoices.length > 1 ? widget.sizeLabels[widget.sizeClass] ?? "" : ""
                        const design = widget.stacked ? "" : widget.designChoices.find(entry => entry.value === widget.widgetDesign)?.label ?? ""
                        return [size, design].filter(part => part.length > 0).join(" · ")
                    }
                    elide: Text.ElideRight
                    color: IrisStyle.textSecondary
                    font.pixelSize: IrisStyle.typeMeta
                }
            }
            Row {
                id: handKeys
                anchors.right: parent.right
                anchors.rightMargin: root.inset
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0
                IrisSizeKeys { anchors.verticalCenter: parent.verticalCenter; widget: hand.shown }
                Item { width: Math.round(4 * root.d); height: 1 }
                Key {
                    readonly property bool plated: hand.shown?.showBackground ?? false
                    visible: hand.roomy && !(hand.shown?.locked ?? false) && (hand.shown?.plateOffered ?? false)
                    implicitWidth: Math.round(38 * root.d)
                    materialIcon: plated ? "layers" : "layers_clear"
                    Accessible.name: plated ? Translation.tr("Hide background") : Translation.tr("Show background")
                    onClicked: hand.shown.setPlate(!plated)
                }
                Key {
                    readonly property bool locked: hand.shown?.locked ?? false
                    visible: hand.roomy || locked
                    implicitWidth: Math.round(38 * root.d)
                    materialIcon: locked ? "lock" : "lock_open"
                    foreground: locked ? IrisStyle.accent : IrisStyle.text
                    Accessible.name: locked ? Translation.tr("Unlock") : Translation.tr("Lock")
                    onClicked: hand.shown._setOutputValue("locked", !locked)
                }
                Key {
                    implicitWidth: Math.round(38 * root.d)
                    materialIcon: "more_horiz"
                    Accessible.name: Translation.tr("Edit")
                    onClicked: hand.shown?.quickControlsOpen ? hand.shown.closeQuickControls() : hand.shown?.openQuickControls("widget")
                }
            }
        }
    }

    Body {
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

    Body {
        at: root.searchBody
        IrisEditSearch {
            id: field
            anchors.fill: parent
            plain: true
            enabled: root.page === "widgets"
            placeholder: root.searchOpen ? Translation.tr("Search widgets") : ""
            onAccepted: root.accepted()
            onDescended: root.descended()
        }
        IrisButton {
            anchors.fill: parent
            anchors.margins: root.inset
            visible: !root.searchOpen
            quiet: true
            buttonRadius: IrisStyle.capsule(height)
            buttonRadiusPressed: buttonRadius
            Accessible.name: Translation.tr("Search")
            onClicked: root.searchAsked()
            // Over the plate the pointer lays, the same glass the field leads with.
            MaterialSymbol {
                anchors.centerIn: parent
                text: "search"
                iconSize: Math.round(24 * root.d)
                font.weight: IrisStyle.weight(Font.Medium)
                color: IrisStyle.accent
            }
        }
    }

    Row {
        id: acts
        anchors.right: parent.right
        anchors.rightMargin: root.edge
        height: parent.height
        spacing: root.gap
        Act {
            materialIcon: "undo"
            enabled: DesktopEditHistory.canUndo
            Accessible.name: Translation.tr("Undo")
            onClicked: DesktopEditHistory.undo()
        }
        IrisButton {
            anchors.verticalCenter: parent.verticalCenter
            implicitHeight: Math.round(46 * root.d)
            implicitWidth: Math.max(Math.round(132 * root.d), doneRow.implicitWidth + Math.round(44 * root.d))
            buttonRadius: IrisStyle.capsule(height)
            buttonRadiusPressed: buttonRadius
            colBackground: PrismTheme.solid
            colBackgroundHover: PrismTheme.keyHover(PrismTheme.solid)
            Accessible.name: Translation.tr("Done")
            onClicked: DesktopEditHistory.finish()
            Row {
                id: doneRow
                anchors.centerIn: parent
                spacing: Math.round(6 * root.d)
                MaterialSymbol {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "check"
                    iconSize: Math.round(20 * root.d)
                    font.weight: Font.Bold
                    color: PrismTheme.inkSolid
                }
                IrisText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Translation.tr("Done")
                    color: PrismTheme.inkSolid
                    font.pixelSize: IrisStyle.typeHeadline
                    font.weight: IrisStyle.weight(Font.DemiBold)
                }
            }
        }
        Act {
            materialIcon: "redo"
            enabled: DesktopEditHistory.canRedo
            Accessible.name: Translation.tr("Redo")
            onClicked: DesktopEditHistory.redo()
        }
    }
    // Said on the page itself, beside the keys it is about.
    IrisText {
        readonly property string said: DesktopEditHistory.exitPending ? Translation.tr("Unsaved · Done saves") : DesktopEditHistory.notice
        anchors.right: acts.left
        anchors.rightMargin: Math.round(16 * root.d)
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, Math.max(0, acts.x - root.searchBody.x - root.searchBody.width - Math.round(32 * root.d)))
        visible: said.length > 0 && width > 60 * root.d
        text: said
        elide: Text.ElideRight
        color: IrisStyle.textSecondary
        font.pixelSize: IrisStyle.typeMeta
    }
}
