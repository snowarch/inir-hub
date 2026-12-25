pragma ComponentBehavior: Bound

// The options, in a window like any other: it can stand beside Zen while its look is tried. Of one size, which has
// Niri float it instead of giving it a column. A few pages, so that what is changed often is not among what is set once.

import QtQuick
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import "defaults.js" as Defaults

FloatingWindow {
    id: window

    required property var options
    // The active family's glass, where its choice of material is kept, and that choice.
    required property var look
    required property var slot
    required property string picked
    required property bool niriHelps
    required property string line
    required property bool zenFound
    // Zen is open and has not read the last change yet.
    required property bool zenWaits
    // The page that is open. Zen's own pages are there while Zen is see-through.
    property string page: "glass"
    readonly property bool zenThere: window.zenFound || window.options.zen
    readonly property var pages: [
        { id: "glass", icon: "blur_on", label: Translation.tr("Glass"), there: true },
        { id: "zen", icon: "web_asset", label: Translation.tr("Zen's window"), there: window.zenThere },
        { id: "bar", icon: "search", label: Translation.tr("Address bar"), there: window.options.zen },
        { id: "extras", icon: "auto_awesome", label: Translation.tr("Extras"), there: window.options.zen }
    ].filter(page => page.there)
    readonly property var shown: window.pages.find(page => page.id === window.page) ?? window.pages[0]
    readonly property bool altered: Defaults.changed(window.options, Defaults.glass, Object.keys(Defaults.glass))
        || Defaults.changed(window.options.others, Defaults.others, Object.keys(Defaults.others))
        || Defaults.changed(window.options.zenLook, Defaults.look, Object.keys(Defaults.look))
    function resetAll(): void {
        const glass = Object.keys(Defaults.glass), others = Object.keys(Defaults.others), look = Object.keys(Defaults.look)
        const then = { glass: Defaults.taken(window.options, glass), others: Defaults.taken(window.options.others, others),
            look: Defaults.taken(window.options.zenLook, look) }
        Defaults.put(window.options, Defaults.glass, glass)
        Defaults.put(window.options.others, Defaults.others, others)
        Defaults.put(window.options.zenLook, Defaults.look, look)
        window.options.before = then
    }
    function undoReset(): void {
        const then = window.options.before
        window.options.before = null
        Defaults.put(window.options, then.glass, Object.keys(then.glass))
        Defaults.put(window.options.others, then.others ?? {}, Object.keys(then.others ?? {}))
        Defaults.put(window.options.zenLook, then.look, Object.keys(then.look))
    }
    signal zenFlipped()
    signal closeRequested()

    readonly property var names: ({
        smoke: Translation.tr("Smoked"), frost: Translation.tr("Frosted"), fluted: Translation.tr("Fluted"),
        prism: Translation.tr("Prism"), glass: Translation.tr("Glass"), liquid: Translation.tr("Liquid"),
        blur: Translation.tr("Plain blur")
    })
    readonly property string notice: !CompositorService.niriNative ? Translation.tr("Zen Surface works on Niri for now.")
        : CompositorConfig.value({ comp: "window-rules", key: "blur" }) === true
            ? Translation.tr("Niri already blurs behind windows, and its blur covers this glass. Turn off Glass behind apps in Settings to see it.")
        : CompositorConfig.error.length > 0 && CompositorConfig.value({ comp: "layout", key: "gaps" }) === undefined
            ? Translation.tr("Niri's layout could not be read: %1").arg(CompositorConfig.error) : ""

    title: Translation.tr("Zen Surface")
    visible: true
    color: Qt.alpha(FamilyStyle.bodySurface, 1)
    implicitWidth: Math.min(Math.round(760 * FamilyStyle.density), (window.screen?.width ?? 1280) - 40)
    implicitHeight: Math.min(Math.round(650 * FamilyStyle.density), (window.screen?.height ?? 800) - 120)
    minimumSize: Qt.size(window.implicitWidth, window.implicitHeight)
    maximumSize: window.minimumSize
    onClosed: window.closeRequested()

    component PageTab: Rectangle {
        id: tab
        required property var modelData
        readonly property bool here: window.shown.id === tab.modelData.id
        function go(): void { window.page = tab.modelData.id }
        width: tabs.width
        height: Math.round(40 * FamilyStyle.density)
        radius: Math.min(height / 2, FamilyStyle.radiusRow)
        color: tab.here ? FamilyStyle.fillActive : over.containsMouse ? FamilyStyle.fillHover : "transparent"
        border.width: tab.activeFocus ? 2 : 0
        border.color: FamilyStyle.accent
        activeFocusOnTab: true
        Keys.onSpacePressed: tab.go()
        Keys.onReturnPressed: tab.go()
        Accessible.role: Accessible.PageTab
        Accessible.name: tab.modelData.label
        Accessible.selected: tab.here
        Accessible.onPressAction: tab.go()
        // Some families' fills are all but the window's colour in a light scheme.
        Rectangle {
            visible: tab.here
            anchors.verticalCenter: parent.verticalCenter
            width: 3
            height: Math.round(18 * FamilyStyle.density)
            radius: 1.5
            color: FamilyStyle.accent
        }
        Row {
            x: Math.round(12 * FamilyStyle.density)
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(10 * FamilyStyle.density)
            MaterialSymbol {
                anchors.verticalCenter: parent.verticalCenter
                text: tab.modelData.icon
                iconSize: Math.round(20 * FamilyStyle.density)
                color: tab.here ? FamilyStyle.accent : FamilyStyle.textSecondary
            }
            Words {
                anchors.verticalCenter: parent.verticalCenter
                text: tab.modelData.label
                color: tab.here ? FamilyStyle.textStrong : FamilyStyle.text
                font.weight: FamilyStyle.weight(tab.here ? Font.DemiBold : Font.Normal)
            }
        }
        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tab.go() }
    }

    Item {
        id: frame
        readonly property real pad: Math.round(20 * FamilyStyle.density)
        anchors.fill: parent
        anchors.margins: frame.pad

        Column {
            id: tabs
            width: Math.round(180 * FamilyStyle.density)
            spacing: Math.round(4 * FamilyStyle.density)
            Repeater { model: window.pages; PageTab {} }
        }
        Item {
            id: side
            anchors.fill: parent
            anchors.leftMargin: tabs.width + frame.pad

            Column {
                id: top
                width: parent.width
                spacing: Math.round(10 * FamilyStyle.density)
                Words {
                    height: shut.height
                    verticalAlignment: Text.AlignVCenter
                    text: window.shown.label
                    color: FamilyStyle.textStrong
                    font.family: FamilyStyle.fontTitle
                    font.pixelSize: FamilyStyle.typeTitle
                    font.weight: FamilyStyle.weight(Font.DemiBold)
                }
                Repeater {
                    model: [window.notice, window.zenWaits
                        ? Translation.tr("Close all of Zen's windows and open it again to see the change.") : ""]
                    Words {
                        required property string modelData
                        width: parent.width
                        visible: modelData.length > 0
                        text: modelData
                        wrapMode: Text.Wrap
                        color: FamilyStyle.accent
                    }
                }
            }

            StyledFlickable {
                id: scroll
                clip: true
                contentHeight: rows.height
                anchors.top: top.bottom
                anchors.topMargin: Math.round(12 * FamilyStyle.density)
                anchors.bottom: foot.visible ? foot.top : parent.bottom
                anchors.bottomMargin: foot.visible ? Math.round(12 * FamilyStyle.density) : 0
                width: parent.width
                Connections {
                    target: window
                    function onShownChanged(): void { scroll.contentY = 0 }
                }

                Column {
                    id: rows
                    width: parent.width
                    spacing: Math.round(12 * FamilyStyle.density)

                    OptionCard {
                        visible: window.shown.id === "glass"
                        OptionPart {
                            label: Translation.tr("Glass behind Zen")
                            aside: Turn {
                                name: Translation.tr("Glass behind Zen")
                                on: window.options.on
                                onToggled: window.options.on = !window.options.on
                            }
                        }
                    }
                    OptionCard {
                        visible: window.shown.id === "glass" && window.options.on
                        OptionPart {
                            label: Translation.tr("Material")
                            holder: window.slot.holder
                            base: window.slot.key === "material" ? Defaults.glass : Defaults.others
                            keys: [window.slot.key]
                            Flow {
                                width: parent.width
                                spacing: Math.round(8 * FamilyStyle.density)
                                Repeater {
                                    model: [""].concat(window.look?.materials ?? [])
                                    Press {
                                        required property string modelData
                                        label: modelData.length > 0 ? window.names[modelData]
                                            : Translation.tr("As the bar: %1").arg(window.names[window.look?.bar ?? "blur"])
                                        // A choice this family has no more is the bar's again.
                                        highlighted: modelData.length > 0 ? window.picked === modelData : !(window.look?.materials.includes(window.picked) ?? false)
                                        Accessible.role: Accessible.RadioButton
                                        Accessible.checked: highlighted
                                        onClicked: window.slot.holder[window.slot.key] = modelData
                                    }
                                }
                            }
                        }
                        OptionRange {
                            holder: window.options
                            base: Defaults.glass
                            key: "density"
                            label: Translation.tr("How dense")
                            detail: Translation.tr("Less shows more of the wallpaper. 100 is as the bar.")
                        }
                        OptionRange {
                            holder: window.options
                            base: Defaults.glass
                            key: "tone"
                            label: Translation.tr("Wallpaper colour")
                            detail: Translation.tr("Tints the glass with it. 0 is as the bar.")
                        }
                    }
                    OptionCard {
                        visible: window.shown.id === "glass" && window.options.on
                        OptionSwitch {
                            visible: window.niriHelps
                            holder: window.options
                            base: Defaults.glass
                            key: "through"
                            label: Translation.tr("Only the wallpaper shows through")
                            detail: Translation.tr("Off, a floating Zen shows the windows under it, blurred.")
                        }
                        OptionPart {
                            visible: !window.niriHelps
                            label: Translation.tr("Over other windows")
                            detail: Translation.tr("A floating window over others hides the glass, and dragging a window drops it. For Niri to help there, add this line to 90-user-extra.kdl:")
                            Press {
                                icon: "content_copy"
                                label: Translation.tr("Copy the line")
                                onClicked: Quickshell.clipboardText = window.line
                            }
                        }
                    }

                    OptionCard {
                        visible: window.shown.id === "zen"
                        OptionPart {
                            label: Translation.tr("See-through Zen")
                            detail: Translation.tr("Zen's own background goes, so the glass is seen. To clear the pages too, add the Zen Internet extension to Zen.")
                            aside: Turn {
                                name: Translation.tr("See-through Zen")
                                on: window.options.zen
                                onToggled: window.zenFlipped()
                            }
                        }
                    }
                    ZenOptions {
                        width: parent.width
                        visible: window.options.zen && window.shown.id !== "glass"
                        look: window.options.zenLook
                        page: window.shown.id
                    }
                }
            }

            Flow {
                id: foot
                visible: window.altered || window.options.before !== null
                anchors.bottom: parent.bottom
                width: parent.width
                spacing: Math.round(8 * FamilyStyle.density)
                Press {
                    visible: window.altered
                    icon: "restart_alt"
                    bare: true
                    label: Translation.tr("Everything back to the defaults")
                    onClicked: window.resetAll()
                }
                Press {
                    visible: window.options.before !== null
                    icon: "undo"
                    label: Translation.tr("Back to my settings")
                    onClicked: window.undoReset()
                }
            }
        }
        Press {
            id: shut
            anchors.right: parent.right
            icon: "close"
            bare: true
            Accessible.name: Translation.tr("Close")
            onClicked: window.closeRequested()
        }
    }
}
