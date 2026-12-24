pragma ComponentBehavior: Bound

// The options, in a window like any other: it can stand beside Zen while its look is tried.

import QtQuick
import Quickshell
import qs.services
import qs.modules.nihil.style
import "defaults.js" as Defaults

FloatingWindow {
    id: window

    required property var options
    required property var materials
    required property bool niriHelps
    required property string line
    required property bool zenFound
    // Zen is open and has not read the last change yet.
    required property bool zenWaits
    property bool zenMore: false
    readonly property bool altered: Defaults.changed(window.options, Defaults.glass, Object.keys(Defaults.glass))
        || Defaults.changed(window.options.zenLook, Defaults.look, Object.keys(Defaults.look))
    function resetAll(): void {
        const glass = Object.keys(Defaults.glass), look = Object.keys(Defaults.look)
        const then = { glass: Defaults.taken(window.options, glass), look: Defaults.taken(window.options.zenLook, look) }
        Defaults.put(window.options, Defaults.glass, glass)
        Defaults.put(window.options.zenLook, Defaults.look, look)
        window.options.before = then
    }
    function undoReset(): void {
        const then = window.options.before
        window.options.before = null
        Defaults.put(window.options, then.glass, Object.keys(then.glass))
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
    color: Qt.alpha(NihilStyle.glassBase, 1)
    implicitWidth: Math.round(NihilStyle.s(620))
    implicitHeight: Math.round(NihilStyle.s(860))
    minimumSize: Qt.size(Math.round(NihilStyle.s(360)), Math.round(NihilStyle.s(320)))
    onClosed: window.closeRequested()

    Item {
        id: page
        readonly property real pad: NihilStyle.s(24)
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: page.pad
        anchors.bottomMargin: page.pad
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width - page.pad * 2, NihilStyle.s(640))

        // What has to be seen wherever the page is scrolled to stands over it, the way back to the defaults under it.
        Column {
            id: top
            width: parent.width
            spacing: NihilStyle.s(10)
            NHead {
                width: parent.width
                title: Translation.tr("Zen Surface")
                NSwitch {
                    anchors.verticalCenter: parent.verticalCenter
                    name: Translation.tr("Zen Surface")
                    on: window.options.on
                    onToggled: window.options.on = !window.options.on
                }
                NButton {
                    icon: "close"
                    tone: "transparent"
                    Accessible.name: Translation.tr("Close")
                    onClicked: window.closeRequested()
                }
            }
            Repeater {
                model: [window.notice, window.zenWaits
                    ? Translation.tr("Zen still looks as before. Close all its windows and open it again to see the change.") : ""]
                NText {
                    required property string modelData
                    width: parent.width
                    visible: modelData.length > 0
                    text: modelData
                    wrapMode: Text.Wrap
                    color: NihilStyle.accent
                }
            }
        }

        NScroller {
            anchors.top: top.bottom
            anchors.topMargin: NihilStyle.s(18)
            anchors.bottom: foot.visible ? foot.top : parent.bottom
            anchors.bottomMargin: foot.visible ? NihilStyle.s(14) : 0
            width: parent.width

            Column {
                id: rows
                width: parent.width
                spacing: NihilStyle.s(22)

                OptionPart {
                    width: parent.width
                    visible: window.zenFound || window.options.zen
                    label: Translation.tr("See-through Zen")
                    detail: Translation.tr("Clears the background and the mist Zen paints over the glass, without a Zen mod. Pages keep a background of their own: the Zen Internet extension clears those, site by site.")
                    Column {
                        width: parent.width
                        spacing: NihilStyle.s(10)
                        Row {
                            spacing: NihilStyle.s(12)
                            NSwitch {
                                anchors.verticalCenter: parent.verticalCenter
                                name: Translation.tr("See-through Zen")
                                on: window.options.zen
                                onToggled: window.zenFlipped()
                            }
                            NButton {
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
                    holder: window.options
                    base: Defaults.glass
                    keys: ["material"]
                    Flow {
                        width: parent.width
                        spacing: NihilStyle.s(8)
                        Repeater {
                            model: [""].concat(window.materials)
                            NButton {
                                required property string modelData
                                label: modelData.length > 0 ? window.names[modelData]
                                    : Translation.tr("As the bar: %1").arg(window.names[NihilStyle.material] ?? window.names.smoke)
                                highlighted: window.options.material === modelData
                                Accessible.role: Accessible.RadioButton
                                Accessible.checked: highlighted
                                onClicked: window.options.material = modelData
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
                        spacing: NihilStyle.s(8)
                        NButton {
                            visible: !window.niriHelps
                            icon: "content_copy"
                            label: Translation.tr("Copy the line")
                            onClicked: Quickshell.clipboardText = window.line
                        }
                        Repeater {
                            model: window.niriHelps ? [true, false] : []
                            NButton {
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
                    NSlider {
                        width: parent.width
                        name: Translation.tr("Wallpaper colour")
                        wheelEnabled: false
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
                    NSlider {
                        width: parent.width
                        name: Translation.tr("Tint")
                        wheelEnabled: false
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
            spacing: NihilStyle.s(8)
            NButton {
                visible: window.altered
                icon: "restart_alt"
                label: Translation.tr("Everything back to the defaults")
                onClicked: window.resetAll()
            }
            NButton {
                visible: window.options.before !== null
                icon: "undo"
                label: Translation.tr("Back to my settings")
                onClicked: window.undoReset()
            }
        }
    }
}
