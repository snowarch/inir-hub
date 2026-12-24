pragma ComponentBehavior: Bound

// The options, in a window like any other: it can stand beside Zen while its look is tried.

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
    property bool zenMore: false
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
        blur: Translation.tr("Compositor blur")
    })
    readonly property string notice: !CompositorService.niriNative ? Translation.tr("Zen Surface works on Niri for now.")
        : CompositorConfig.value({ comp: "window-rules", key: "blur" }) === true
            ? Translation.tr("Niri already blurs behind windows, and its blur covers this glass. Turn off Glass behind apps in Settings to see it.")
        : CompositorConfig.error.length > 0 && CompositorConfig.value({ comp: "layout", key: "gaps" }) === undefined
            ? Translation.tr("Niri's layout could not be read: %1").arg(CompositorConfig.error) : ""

    title: Translation.tr("Zen Surface")
    visible: true
    color: Qt.alpha(FamilyStyle.bodySurface, 1)
    implicitWidth: Math.round(620 * FamilyStyle.density)
    implicitHeight: Math.round(860 * FamilyStyle.density)
    minimumSize: Qt.size(Math.round(360 * FamilyStyle.density), Math.round(320 * FamilyStyle.density))
    onClosed: window.closeRequested()

    Item {
        id: page
        readonly property real pad: Math.round(24 * FamilyStyle.density)
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: page.pad
        anchors.bottomMargin: page.pad
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width - page.pad * 2, Math.round(640 * FamilyStyle.density))

        // What has to be seen wherever the page is scrolled to stands over it, the way back to the defaults under it.
        Column {
            id: top
            width: parent.width
            spacing: Math.round(10 * FamilyStyle.density)
            Item {
                width: parent.width
                height: Math.round(36 * FamilyStyle.density)
                Words {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Translation.tr("Zen Surface")
                    color: FamilyStyle.textStrong
                    font.family: FamilyStyle.fontTitle
                    font.pixelSize: FamilyStyle.typeTitle
                    font.weight: FamilyStyle.weight(Font.DemiBold)
                }
                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Math.round(10 * FamilyStyle.density)
                    Turn {
                        anchors.verticalCenter: parent.verticalCenter
                        name: Translation.tr("Zen Surface")
                        on: window.options.on
                        onToggled: window.options.on = !window.options.on
                    }
                    Press {
                        icon: "close"
                        bare: true
                        Accessible.name: Translation.tr("Close")
                        onClicked: window.closeRequested()
                    }
                }
            }
            Repeater {
                model: [window.notice, window.zenWaits
                    ? Translation.tr("Zen still looks as before. Close all its windows and open it again to see the change.") : ""]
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
            clip: true
            contentHeight: rows.height
            anchors.top: top.bottom
            anchors.topMargin: Math.round(18 * FamilyStyle.density)
            anchors.bottom: foot.visible ? foot.top : parent.bottom
            anchors.bottomMargin: foot.visible ? Math.round(14 * FamilyStyle.density) : 0
            width: parent.width

            Column {
                id: rows
                width: parent.width
                spacing: Math.round(22 * FamilyStyle.density)

                OptionPart {
                    width: parent.width
                    visible: window.zenFound || window.options.zen
                    label: Translation.tr("See-through Zen")
                    detail: Translation.tr("Clears the background and the mist Zen paints over the glass, without a Zen mod. Pages keep a background of their own: the Zen Internet extension clears those, site by site.")
                    Column {
                        width: parent.width
                        spacing: Math.round(10 * FamilyStyle.density)
                        Row {
                            spacing: Math.round(12 * FamilyStyle.density)
                            Turn {
                                anchors.verticalCenter: parent.verticalCenter
                                name: Translation.tr("See-through Zen")
                                on: window.options.zen
                                onToggled: window.zenFlipped()
                            }
                            Press {
                                visible: window.options.zen
                                icon: window.zenMore ? "expand_less" : "tune"
                                label: window.zenMore ? Translation.tr("Fewer options") : Translation.tr("How Zen looks")
                                Accessible.expanded: window.zenMore
                                onClicked: window.zenMore = !window.zenMore
                            }
                        }
                    }
                }
                ZenOptions {
                    width: parent.width
                    visible: window.options.zen && window.zenMore
                    look: window.options.zenLook
                }

                OptionPart {
                    width: parent.width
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

                OptionPart {
                    width: parent.width
                    label: Translation.tr("Over other windows")
                    holder: window.options
                    base: Defaults.glass
                    keys: ["through"]
                    detail: !window.niriHelps
                        ? Translation.tr("A floating window over others hides the glass, and dragging a window drops it. For Niri to help there, add this line to 90-user-extra.kdl:")
                        : window.options.through
                            ? Translation.tr("The glass looks the same everywhere. The windows behind it are not seen, only the wallpaper.")
                            : Translation.tr("Niri blurs the windows behind it in the material's colours and grain, without its ribs or lens.")
                    Flow {
                        width: parent.width
                        spacing: Math.round(8 * FamilyStyle.density)
                        Press {
                            visible: !window.niriHelps
                            icon: "content_copy"
                            label: Translation.tr("Copy the line")
                            onClicked: Quickshell.clipboardText = window.line
                        }
                        Repeater {
                            model: window.niriHelps ? [true, false] : []
                            Press {
                                required property bool modelData
                                label: modelData ? Translation.tr("The same glass") : Translation.tr("Blur the windows")
                                highlighted: window.options.through === modelData
                                Accessible.role: Accessible.RadioButton
                                Accessible.checked: highlighted
                                onClicked: window.options.through = modelData
                            }
                        }
                    }
                }
                OptionPart {
                    width: parent.width
                    label: Translation.tr("Wallpaper colour")
                    holder: window.options
                    base: Defaults.glass
                    keys: ["tone"]
                    detail: Translation.tr("At 0 the glass is as neutral as the bar's.")
                    value: Math.round(window.options.tone * 100) + " %"
                    Slide {
                        width: parent.width
                        name: Translation.tr("Wallpaper colour")
                        value: window.options.tone
                        onMoved: value => window.options.tone = value
                    }
                }
                OptionPart {
                    width: parent.width
                    label: Translation.tr("Tint")
                    holder: window.options
                    base: Defaults.glass
                    keys: ["density"]
                    detail: Translation.tr("At 100 the glass is as dense as the bar's. Lower lets more of the wallpaper through.")
                    value: Math.round(window.options.density * 100) + " %"
                    Slide {
                        width: parent.width
                        name: Translation.tr("Tint")
                        value: window.options.density
                        onMoved: value => window.options.density = value
                    }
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
}
