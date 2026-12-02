pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.services
import qs.modules.common
import qs.modules.shared.background.widgets
import qs.modules.nihil.style

// Every widget at once, the shelf's Style page: the design they wear, their plate and outline, what the Material
// drawings take, and the lock. A row shows only while a widget on the desktop answers to it; "Mixed" when they differ.
Item {
    id: root

    readonly property real pad: NihilStyle.s(4)
    readonly property var designLabels: ({ nihil: "NiHiL", iris: "iRiS", prism: "Prism", material: "Material", instrument: "iNstrument", readout: "Readout" })
    readonly property var designGlyphs: ({ nihil: "blur_circular", iris: "blur_on", prism: "flare", material: "widgets", instrument: "avg_pace", readout: "view_agenda" })
    readonly property var designs: DesktopWidgetDesign.spec.choices.map(value => [value, root.designLabels[value] ?? value, root.designGlyphs[value] ?? "widgets"])

    component Part: Column {
        id: part
        required property string title
        required property string glyph
        width: parent?.width ?? 0
        spacing: NihilStyle.s(10)
        Item {
            width: part.width
            height: NihilStyle.s(30)
            NIcon {
                anchors.verticalCenter: parent.verticalCenter
                text: part.glyph
                size: NihilStyle.s(18)
                color: NihilStyle.textSecondary
            }
            NText {
                anchors.verticalCenter: parent.verticalCenter
                x: NihilStyle.s(28)
                width: parent.width - x
                text: part.title
                elide: Text.ElideRight
                font.pixelSize: NihilStyle.textBody
                font.weight: Font.DemiBold
            }
        }
    }
    component Mixed: NText {
        text: Translation.tr("Mixed")
        color: NihilStyle.textSecondary
        font.pixelSize: NihilStyle.textCaption
        font.weight: Font.Medium
    }
    component EverySwitch: Item {
        id: every
        required property string key
        required property string label
        readonly property string shared: DesktopWidgetOptions.everyState(every.key)
        visible: every.shared !== ""
        width: parent?.width ?? 0
        height: NihilStyle.s(36)
        NText {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - toggle.width - (mixed.visible ? mixed.implicitWidth + NihilStyle.s(10) : 0) - NihilStyle.s(10)
            text: every.label
            elide: Text.ElideRight
            font.pixelSize: NihilStyle.textSmall
        }
        Mixed {
            id: mixed
            anchors.right: toggle.left
            anchors.rightMargin: NihilStyle.s(10)
            anchors.verticalCenter: parent.verticalCenter
            visible: every.shared === "mixed"
        }
        NSwitch {
            id: toggle
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            on: every.shared === "true"
            name: every.label
            onToggled: DesktopWidgetOptions.setEvery(every.key, every.shared !== "true")
        }
    }
    component Range: Column {
        id: range
        required property string label
        property real value: 0
        property real from: 0
        property real to: 100
        property real step: 5
        property string unit: " %"
        property string lowLabel: ""
        property bool mixed: false
        signal picked(real value)
        width: parent?.width ?? 0
        spacing: NihilStyle.s(2)
        Item {
            width: range.width
            height: NihilStyle.s(22)
            NText {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - reading.implicitWidth - NihilStyle.s(10)
                text: range.label
                elide: Text.ElideRight
                font.pixelSize: NihilStyle.textSmall
            }
            NText {
                id: reading
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: range.mixed ? Translation.tr("Mixed")
                    : range.lowLabel.length > 0 && range.value <= range.from ? range.lowLabel : Math.round(range.value) + range.unit
                color: NihilStyle.textSecondary
                font.pixelSize: NihilStyle.textCaption
                font.weight: Font.Medium
            }
        }
        NSlider {
            width: range.width
            height: NihilStyle.s(20)
            from: range.from
            to: range.to
            stepSize: range.step
            value: range.value
            name: range.label
            onSeekRequested: next => range.picked(next)
        }
    }
    component EveryRange: Range {
        id: everyRange
        required property string key
        property real factor: 1
        property real fallback: 0
        readonly property string shared: DesktopWidgetOptions.everyState(everyRange.key)
        visible: everyRange.shared !== ""
        mixed: everyRange.shared === "mixed"
        value: everyRange.mixed || everyRange.shared === "" ? everyRange.fallback : Math.round(Number(everyRange.shared) * everyRange.factor)
        onPicked: next => DesktopWidgetOptions.setEvery(everyRange.key, next / everyRange.factor)
    }

    Flickable {
        id: scroller
        anchors.fill: parent
        anchors.leftMargin: root.pad
        anchors.rightMargin: root.pad
        contentWidth: width
        contentHeight: parts.implicitHeight + NihilStyle.s(16)
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Column {
            id: parts
            y: NihilStyle.s(4)
            width: scroller.width
            spacing: NihilStyle.s(20)

            Part {
                title: Translation.tr("Design")
                glyph: "palette"
                NihilChips {
                    width: parent.width
                    options: root.designs
                    current: DesktopWidgetDesign.shared
                    onPicked: value => DesktopWidgetDesign.apply(String(value))
                }
                NButton {
                    visible: DesktopWidgetDesign.canUndo
                    icon: "undo"
                    label: Translation.tr("Undo")
                    tone: "transparent"
                    onClicked: DesktopWidgetDesign.undo()
                }
            }

            Part {
                id: plate
                readonly property string ink: DesktopWidgetOptions.everyState("colorMode")
                visible: DesktopWidgetOptions.everyState("showBackground") !== "" || DesktopWidgetOptions.everyState("showBorder") !== ""
                title: Translation.tr("Look")
                glyph: "crop_square"
                EverySwitch { key: "showBackground"; label: Translation.tr("Background") }
                EveryRange { key: "backgroundOpacity"; factor: 100; fallback: 16; step: 2; label: Translation.tr("Background strength") }
                EverySwitch { key: "useBlur"; label: Translation.tr("Blur background") }
                EveryRange { key: "blurStrength"; fallback: 100; to: 150; label: Translation.tr("Blur strength") }
                EveryRange { key: "cornerRadius"; fallback: -1; from: -1; to: 48; step: 1; unit: " px"; lowLabel: Translation.tr("Theme"); label: Translation.tr("Corners") }
                EverySwitch { key: "showBorder"; label: Translation.tr("Outline") }
                EveryRange { key: "borderOpacity"; factor: 100; fallback: 8; step: 2; label: Translation.tr("Outline strength") }
                Column {
                    visible: plate.ink !== ""
                    width: parent.width
                    spacing: NihilStyle.s(8)
                    Item {
                        width: parent.width
                        height: NihilStyle.s(22)
                        NText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: Translation.tr("Ink")
                            font.pixelSize: NihilStyle.textSmall
                        }
                        Mixed {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            visible: plate.ink === "mixed"
                        }
                    }
                    NihilChips {
                        width: parent.width
                        options: [["auto", "Auto", "contrast"], ["light", "Light ink", "light_mode"], ["dark", "Dark ink", "dark_mode"]]
                        current: plate.ink
                        onPicked: value => DesktopWidgetOptions.setEvery("colorMode", value)
                    }
                }
                EveryRange { key: "widgetOpacity"; fallback: 100; from: 10; label: Translation.tr("Opacity") }
                EveryRange { key: "dim"; label: Translation.tr("Dimming") }
            }

            Part {
                title: Translation.tr("Arrange")
                glyph: "drag_pan"
                Range {
                    readonly property real faded: { void Config.revision; return Number(Config.getNestedValue("background.widgets.dynamicOpacity", 0)) || 0 }
                    label: Translation.tr("Fade with windows")
                    value: faded
                    step: 10
                    lowLabel: Translation.tr("Off")
                    onPicked: next => Config.setNestedValue("background.widgets.dynamicOpacity", Math.round(next))
                }
                EverySwitch { key: "locked"; label: Translation.tr("Lock every widget") }
            }
        }
    }
}
