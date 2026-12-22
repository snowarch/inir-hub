pragma ComponentBehavior: Bound

// The Material card: the speed as the figure, what it does to the song beside it, the slider at the foot. Small drops
// the song. Under iRiS the family's own face draws instead.
import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.shared.background.widgets

AbstractBackgroundWidget {
    id: root

    configEntryName: "custom.music-speed"
    defaultConfig: ({ placementStrategy: "free", widgetScale: 100, widgetOpacity: 100, colorMode: "auto", dim: 0, showBackground: true, backgroundOpacity: 0.16, borderWidth: 1, borderOpacity: 0.2, cornerRadius: -1, useBlur: false, x: 240, y: 240 })
    needsColText: true

    readonly property bool working: Speed.usable && Speed.problem.length === 0
    readonly property real k: Math.max(0.4, Math.min(root.width / (root.isSmall ? 176 : 368), root.height / 176))
    function px(v: real): int { return Math.round(v * root.k) }
    implicitWidth: root.footprintWidth
    implicitHeight: root.footprintHeight

    WidgetSurface {
        anchors.fill: parent
        widget: root
        shown: !root.familyFaced && (root.backgroundOpacity > 0 || root.borderWidth > 0 || root.effectiveBlur)
        surfaceColor: root.widgetInk
        surfaceAccent: root.widgetAccent3
    }

    Loader {
        anchors.fill: parent
        anchors.margins: root.px(16)
        active: !root.familyFaced
        sourceComponent: ColumnLayout {
            id: card
            // The figure follows the hand; the sound follows on release.
            readonly property real shown: slider.pressed ? Speed.snap(slider.value) : Speed.rate
            spacing: root.px(4)

            RowLayout {
                Layout.fillWidth: true
                spacing: root.px(6)
                MaterialSymbol {
                    text: "speed"
                    fill: 1
                    iconSize: root.px(Appearance.font.pixelSize.normal)
                    color: root.widgetAccent3Visible
                }
                StyledText {
                    Layout.fillWidth: true
                    text: root.working && !root.isSmall ? Speed.app : Translation.tr("Speed")
                    elide: Text.ElideRight
                    font.pixelSize: root.px(Appearance.font.pixelSize.smaller)
                    font.weight: Font.DemiBold
                    font.capitalization: root.widgetCapitalization
                    color: root.widgetInkMuted
                }
                RippleButton {
                    implicitWidth: root.px(28)
                    implicitHeight: implicitWidth
                    buttonRadius: height / 2
                    opacity: root.working && Speed.rate !== 1 ? 1 : 0
                    enabled: opacity > 0
                    colBackground: "transparent"
                    Accessible.name: Translation.tr("Normal speed")
                    onClicked: Speed.choose(1)
                    contentItem: MaterialSymbol {
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: "restart_alt"
                        iconSize: root.px(Appearance.font.pixelSize.larger)
                        color: root.widgetInk
                    }
                }
            }
            GridLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: root.working
                columns: root.isSmall ? 1 : 2
                columnSpacing: root.px(14)
                rowSpacing: 0
                StyledText {
                    text: Speed.percent(card.shown)
                    font.family: root.widgetNumbersFamily
                    font.pixelSize: root.px(root.isSmall ? 38 : 50)
                    font.weight: Font.Bold
                    font.features: ({ "tnum": 1 })
                    color: card.shown === 1 ? root.widgetInk : root.widgetAccentVisible
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    StyledText {
                        Layout.fillWidth: true
                        text: Speed.word(card.shown)
                        elide: Text.ElideRight
                        font.pixelSize: root.px(root.isSmall ? Appearance.font.pixelSize.smaller : Appearance.font.pixelSize.large)
                        font.weight: Font.DemiBold
                        color: root.widgetInk
                    }
                    StyledText {
                        Layout.fillWidth: true
                        visible: !root.isSmall
                        text: Speed.line
                        elide: Text.ElideRight
                        font.pixelSize: root.px(Appearance.font.pixelSize.small)
                        color: root.widgetInkMuted
                    }
                }
            }
            StyledSlider {
                id: slider
                Layout.fillWidth: true
                visible: root.working
                from: Speed.least
                to: Speed.most
                stopIndicatorValues: [1]
                highlightColor: root.widgetAccentVisible
                handleColor: root.widgetAccentVisible
                trackColor: ColorUtils.applyAlpha(root.widgetInk, 0.16)
                Accessible.name: Translation.tr("Speed")
                Binding on value { when: !slider.pressed; value: Speed.rate }
                onPressedChanged: if (!pressed) Speed.choose(value)
                onMoved: if (!pressed) Speed.choose(value)
            }
            StyledText {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: !root.working
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap
                text: Speed.line
                font.pixelSize: root.px(Appearance.font.pixelSize.small)
                color: Speed.problem.length > 0 ? Appearance.colors.colError : root.widgetInkMuted
            }
        }
    }
}
