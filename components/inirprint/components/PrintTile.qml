pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common.functions
import qs.modules.common.widgets
import "../state"

MouseArea {
    id: root

    property string glyph: "print"
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property bool showArrow: false
    signal triggered()

    readonly property real d: PrinterStyle.density
    property real litVal: root.active ? 1.0 : 0.0
    Behavior on litVal { NumberAnimation { duration: PrinterStyle.revealDuration; easing.type: Easing.OutCubic } }
    readonly property color fg: ColorUtils.mix(PrinterStyle.inkOnAccentFill, PrinterStyle.text, root.litVal)
    readonly property color subFg: ColorUtils.mix(ColorUtils.applyAlpha(PrinterStyle.inkOnAccentFill, 0.78), PrinterStyle.subtext, root.litVal)

    implicitHeight: Math.round(54 * root.d)
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    opacity: root.enabled ? 1.0 : 0.45
    onClicked: root.triggered()

    PrintPlate {
        anchors.fill: parent
        radius: PrinterStyle.isAnsi ? 0 : (PrinterStyle.isNihil ? Math.round(height / 2) : PrinterStyle.radiusCard)
        lit: root.active
        color: ColorUtils.mix(
            PrinterStyle.accentFill,
            root.containsMouse ? PrinterStyle.fillHover : PrinterStyle.formPlate,
            root.litVal
        )
        scale: root.pressed ? PrinterStyle.pressScale(0.98) : 1.0
        Behavior on scale { NumberAnimation { duration: PrinterStyle.feedbackDuration; easing.type: PrinterStyle.feedbackEasing } }
        Behavior on color { ColorAnimation { duration: PrinterStyle.feedbackDuration } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Math.round(14 * root.d)
            anchors.rightMargin: Math.round(12 * root.d)
            spacing: Math.round(10 * root.d)

            Text {
                visible: PrinterStyle.isAnsi
                text: root.active ? "[x]" : " > "
                textFormat: Text.PlainText
                color: root.active ? root.fg : PrinterStyle.accent
                font.family: PrinterStyle.fontMono
                font.pixelSize: PrinterStyle.typeMeta
                font.weight: root.active ? Font.Bold : Font.Normal
                renderType: Text.NativeRendering
            }

            MaterialSymbol {
                visible: !PrinterStyle.isAnsi
                text: root.glyph
                iconSize: Math.round(19 * root.d)
                fill: root.active ? 1 : 0
                color: root.active ? root.fg : PrinterStyle.accent
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.round(1 * root.d)

                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: root.title
                    color: root.fg
                    font.family: PrinterStyle.fontMain
                    font.pixelSize: PrinterStyle.typeMeta
                    font.weight: PrinterStyle.weight(Font.DemiBold)
                }

                StyledText {
                    visible: root.subtitle.length > 0
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: root.subtitle
                    color: root.subFg
                    font.family: PrinterStyle.fontMain
                    font.pixelSize: Math.max(9.5, Math.round(10.5 * root.d))
                }
            }

            MaterialSymbol {
                visible: root.showArrow
                text: "chevron_right"
                iconSize: Math.round(16 * root.d)
                color: root.subFg
            }
        }
    }
}
