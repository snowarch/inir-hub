pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common.functions
import qs.modules.common.widgets
import "../state"

// 5-family adaptive button (1:1 twin of PrintButton / CalButton / ConnectButton):
// Ripple + press-scale in Material/Waffle, clean borderless pills in iRiS/NiHiL,
// and `[ label ]` bracketed monospace buttons in ANSi!
RippleButton {
    id: root

    default property alias contentData: customContent.data
    property string glyph: ""
    property bool selected: false
    property bool quiet: false
    property bool emphasized: false
    property bool destructive: false
    property bool compact: false
    property color foreground: root.emphasized || ((VoiceStyle.isNihil || VoiceStyle.isAnsi) && root.selected)
        ? VoiceStyle.inkOnAccentFill
        : root.destructive
            ? VoiceStyle.danger
            : root.selected
                ? VoiceStyle.accent
                : VoiceStyle.text

    readonly property bool hasGlyph: !VoiceStyle.isAnsi && root.glyph.length > 0 && root.text.length > 0
    readonly property int baseH: root.compact ? 26 : 32

    opacity: root.enabled ? 1.0 : 0.42
    Behavior on opacity { NumberAnimation { duration: 120 } }

    implicitWidth: Math.max(Math.round(root.baseH * VoiceStyle.density),
        root.text.length > 0
            ? label.implicitWidth + Math.round((root.hasGlyph ? (root.compact ? 32 : 40) : (root.compact ? 16 : 22)) * VoiceStyle.density)
            : Math.round(root.baseH * VoiceStyle.density))
    implicitHeight: Math.max(Math.round(root.baseH * VoiceStyle.density),
        root.text.length > 0 ? label.implicitHeight + Math.round((root.compact ? 8 : 12) * VoiceStyle.density) : Math.round(root.baseH * VoiceStyle.density))
    Layout.minimumHeight: root.text.length > 0 ? label.implicitHeight + Math.round((root.compact ? 6 : 10) * VoiceStyle.density) : 0

    toggled: root.selected && !root.emphasized
    buttonRadius: VoiceStyle.isAnsi ? 0 : (VoiceStyle.isNihil ? Math.round(height / 2) : VoiceStyle.radiusButton)
    buttonRadiusPressed: VoiceStyle.isAnsi ? 0 : (VoiceStyle.isNihil ? Math.round(height / 2) : Math.max(3, VoiceStyle.radiusButton - 2))
    rippleEnabled: !VoiceStyle.isIris && !VoiceStyle.isNihil && !VoiceStyle.isAnsi
    stateTransitionsEnabled: VoiceStyle.motionEnabled
    pressScaleEnabled: !VoiceStyle.isAnsi
    cookieMorphing: false

    colBackground: root.emphasized
        ? (root.destructive ? VoiceStyle.danger : VoiceStyle.accentFill)
        : root.quiet
            ? ColorUtils.applyAlpha(VoiceStyle.formPlate, 0)
            : (root.destructive
                ? VoiceStyle.tintFill(VoiceStyle.danger)
                : (VoiceStyle.isAnsi ? ColorUtils.applyAlpha(VoiceStyle.formPlate, 0) : VoiceStyle.formPlate))
    colBackgroundHover: root.emphasized
        ? (root.destructive ? VoiceStyle.danger : VoiceStyle.accentHover)
        : (root.destructive ? VoiceStyle.tintFillHover(VoiceStyle.danger) : VoiceStyle.fillHover)
    colBackgroundToggled: (VoiceStyle.isNihil || VoiceStyle.isAnsi) ? VoiceStyle.accentFill : VoiceStyle.tintFill(VoiceStyle.accent)
    colBackgroundToggledHover: (VoiceStyle.isNihil || VoiceStyle.isAnsi) ? VoiceStyle.accentHover : VoiceStyle.tintFillHover(VoiceStyle.accent)
    colRipple: VoiceStyle.tintFill(root.destructive ? VoiceStyle.danger : VoiceStyle.accent)
    colRippleToggled: VoiceStyle.tintFillHover(VoiceStyle.accent)

    Accessible.name: root.text
    Accessible.role: Accessible.Button
    Accessible.checked: root.selected

    Rectangle {
        anchors.fill: parent
        z: 1
        radius: root.buttonEffectiveRadius
        color: "transparent"
        border.width: root.visualFocus ? 2
            : (VoiceStyle.isAnsi
                ? (!root.quiet || root.hovered || root.selected || root.emphasized ? 1 : 0)
                : (VoiceStyle.isNihil
                    ? (root.hovered && !root.emphasized && !root.selected ? 1 : 0)
                    : (!VoiceStyle.isIris && !root.quiet && !root.emphasized && !root.toggled ? 1 : 0)))
        border.color: root.visualFocus || (VoiceStyle.isAnsi && (root.hovered || root.selected || root.emphasized))
            ? (root.destructive ? VoiceStyle.danger : VoiceStyle.accent)
            : VoiceStyle.plateEdge
        visible: border.width > 0
    }

    contentItem: Item {
        id: contentHost

        Row {
            anchors.centerIn: parent
            spacing: Math.round((root.compact ? 4 : 6) * VoiceStyle.density)
            visible: root.text.length > 0

            MaterialSymbol {
                visible: root.hasGlyph
                anchors.verticalCenter: parent.verticalCenter
                text: root.glyph
                iconSize: Math.round((root.compact ? 14 : 15) * VoiceStyle.density)
                color: root.foreground
            }

            StyledText {
                id: label
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, Math.max(0, contentHost.width - Math.round((root.hasGlyph ? 30 : 12) * VoiceStyle.density)))
                elide: Text.ElideRight
                text: VoiceStyle.isAnsi ? `[ ${VoiceStyle.say(root.text)} ]` : root.text
                color: root.foreground
                font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                font.pixelSize: root.compact ? VoiceStyle.typeCaption : VoiceStyle.typeMeta
                font.weight: root.emphasized || root.selected
                    ? VoiceStyle.weight(Font.DemiBold)
                    : VoiceStyle.weight(Font.Medium)
                horizontalAlignment: Text.AlignHCenter
            }
        }

        Item {
            id: customContent
            anchors.fill: parent
        }
    }
}
