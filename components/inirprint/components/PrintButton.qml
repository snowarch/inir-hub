pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common.functions
import qs.modules.common.widgets
import "../state"

RippleButton {
    id: root

    default property alias contentData: customContent.data
    property string glyph: ""
    property bool selected: false
    property bool quiet: false
    property bool emphasized: false
    property bool destructive: false
    property color foreground: root.emphasized || ((PrinterStyle.isNihil || PrinterStyle.isAnsi) && root.selected)
        ? PrinterStyle.inkOnAccentFill
        : root.destructive
            ? PrinterStyle.danger
            : root.selected
                ? PrinterStyle.accent
                : PrinterStyle.text

    readonly property bool hasGlyph: !PrinterStyle.isAnsi && root.glyph.length > 0 && root.text.length > 0

    opacity: root.enabled ? 1.0 : 0.42
    Behavior on opacity { NumberAnimation { duration: 120 } }

    implicitWidth: Math.max(Math.round(32 * PrinterStyle.density),
        root.text.length > 0
            ? label.implicitWidth + Math.round((root.hasGlyph ? 40 : 22) * PrinterStyle.density)
            : Math.round(32 * PrinterStyle.density))
    implicitHeight: Math.max(Math.round(32 * PrinterStyle.density),
        root.text.length > 0 ? label.implicitHeight + Math.round(12 * PrinterStyle.density) : Math.round(32 * PrinterStyle.density))
    Layout.minimumHeight: root.text.length > 0 ? label.implicitHeight + Math.round(10 * PrinterStyle.density) : 0

    toggled: root.selected && !root.emphasized
    buttonRadius: PrinterStyle.isAnsi ? 0 : (PrinterStyle.isNihil ? Math.round(height / 2) : PrinterStyle.radiusButton)
    buttonRadiusPressed: PrinterStyle.isAnsi ? 0 : (PrinterStyle.isNihil ? Math.round(height / 2) : Math.max(3, PrinterStyle.radiusButton - 2))
    rippleEnabled: !PrinterStyle.isIris && !PrinterStyle.isNihil && !PrinterStyle.isAnsi
    stateTransitionsEnabled: PrinterStyle.motionEnabled
    pressScaleEnabled: !PrinterStyle.isAnsi
    cookieMorphing: false

    colBackground: root.emphasized
        ? (root.destructive ? PrinterStyle.danger : PrinterStyle.accentFill)
        : root.quiet
            ? ColorUtils.applyAlpha(PrinterStyle.formPlate, 0)
            : (root.destructive
                ? PrinterStyle.tintFill(PrinterStyle.danger)
                : (PrinterStyle.isAnsi ? ColorUtils.applyAlpha(PrinterStyle.formPlate, 0) : PrinterStyle.formPlate))
    colBackgroundHover: root.emphasized
        ? (root.destructive ? PrinterStyle.danger : PrinterStyle.accentHover)
        : (root.destructive ? PrinterStyle.tintFillHover(PrinterStyle.danger) : PrinterStyle.fillHover)
    colBackgroundToggled: (PrinterStyle.isNihil || PrinterStyle.isAnsi) ? PrinterStyle.accentFill : PrinterStyle.tintFill(PrinterStyle.accent)
    colBackgroundToggledHover: (PrinterStyle.isNihil || PrinterStyle.isAnsi) ? PrinterStyle.accentHover : PrinterStyle.tintFillHover(PrinterStyle.accent)
    colRipple: PrinterStyle.tintFill(root.destructive ? PrinterStyle.danger : PrinterStyle.accent)
    colRippleToggled: PrinterStyle.tintFillHover(PrinterStyle.accent)

    Accessible.name: root.text
    Accessible.role: Accessible.Button
    Accessible.checked: root.selected

    Rectangle {
        anchors.fill: parent
        z: 1
        radius: root.buttonEffectiveRadius
        color: "transparent"
        border.width: root.visualFocus ? 2
            : (PrinterStyle.isAnsi
                ? (!root.quiet || root.hovered || root.selected || root.emphasized ? 1 : 0)
                : (PrinterStyle.isNihil
                    ? (root.hovered && !root.emphasized && !root.selected ? 1 : 0)
                    : (!PrinterStyle.isIris && !root.quiet && !root.emphasized && !root.toggled ? 1 : 0)))
        border.color: root.visualFocus || (PrinterStyle.isAnsi && (root.hovered || root.selected || root.emphasized))
            ? (root.destructive ? PrinterStyle.danger : PrinterStyle.accent)
            : PrinterStyle.plateEdge
        visible: border.width > 0
    }

    contentItem: Item {
        id: contentHost

        Row {
            anchors.centerIn: parent
            spacing: Math.round(6 * PrinterStyle.density)
            visible: root.text.length > 0

            MaterialSymbol {
                visible: root.hasGlyph
                anchors.verticalCenter: parent.verticalCenter
                text: root.glyph
                iconSize: Math.round(15 * PrinterStyle.density)
                color: root.foreground
            }

            StyledText {
                id: label
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, Math.max(0, contentHost.width - Math.round((root.hasGlyph ? 34 : 14) * PrinterStyle.density)))
                elide: Text.ElideRight
                text: PrinterStyle.isAnsi ? `[ ${PrinterStyle.say(root.text)} ]` : root.text
                color: root.foreground
                font.family: PrinterStyle.isAnsi ? PrinterStyle.fontMono : PrinterStyle.fontMain
                font.pixelSize: PrinterStyle.typeMeta
                font.weight: root.emphasized || root.selected
                    ? PrinterStyle.weight(Font.DemiBold)
                    : PrinterStyle.weight(Font.Medium)
                horizontalAlignment: Text.AlignHCenter
            }
        }

        Item {
            id: customContent
            anchors.fill: parent
        }
    }
}
