pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import "../state"

// High-contrast action button: disabled state always uses fillQuiet + muted ink + subtle border.
Rectangle {
    id: btn

    property string text: ""
    property string glyph: ""
    property string accessibleLabel: btn.text
    property bool primary: false
    property bool dangerTone: false
    property bool activeChoice: false
    property bool enabledBtn: true
    property bool iconOnly: btn.text.length === 0

    signal clicked()

    readonly property real d: CastStyle.density
    readonly property color fgColor: !btn.enabledBtn ? CastStyle.muted
        : btn.dangerTone ? CastStyle.danger
        : btn.primary ? CastStyle.inkOnAccent
        : btn.activeChoice ? CastStyle.accent
        : btn.iconOnly ? CastStyle.subtext
        : CastStyle.text

    implicitWidth: btn.iconOnly ? Math.round(32 * btn.d) : Math.max(Math.round(56 * btn.d), row.implicitWidth + Math.round(22 * btn.d))
    implicitHeight: Math.round(34 * btn.d)
    Layout.minimumWidth: btn.iconOnly ? Math.round(32 * btn.d) : Math.min(btn.implicitWidth, Math.round(90 * btn.d))
    radius: btn.iconOnly ? CastStyle.pillRadius(height) : CastStyle.radiusRow
    opacity: btn.enabledBtn ? 1.0 : 0.72
    color: !btn.enabledBtn ? CastStyle.fillQuiet
        : btn.dangerTone ? (mouse.containsMouse ? CastStyle.tintFillHover(CastStyle.danger) : CastStyle.tintFill(CastStyle.danger))
        : btn.primary ? CastStyle.accent
        : btn.activeChoice ? CastStyle.tintFill(CastStyle.accent)
        : mouse.pressed ? CastStyle.fillActive
        : mouse.containsMouse ? CastStyle.fillHover
        : btn.iconOnly ? "transparent" : CastStyle.surface
    border.width: (btn.iconOnly && !btn.activeChoice && btn.enabledBtn && !(CastStyle.isAnsi && mouse.containsMouse)) ? 0 : 1
    border.color: !btn.enabledBtn ? CastStyle.border
        : btn.dangerTone ? CastStyle.tintBorder(CastStyle.danger)
        : (btn.primary || btn.activeChoice) ? CastStyle.accent
        : (CastStyle.isAnsi && mouse.containsMouse) ? CastStyle.hairlineStrong
        : CastStyle.border
    scale: (btn.enabledBtn && mouse.pressed) ? CastStyle.pressScale(0.96) : 1.0

    Accessible.role: Accessible.Button
    Accessible.name: btn.accessibleLabel

    Behavior on color { ColorAnimation { duration: CastStyle.feedbackDuration } }
    Behavior on scale {
        NumberAnimation {
            duration: CastStyle.feedbackDuration
            easing.type: CastStyle.feedbackEasing
        }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        width: Math.min(parent.width - Math.round(10 * btn.d), implicitWidth)
        spacing: Math.round(6 * btn.d)

        MaterialSymbol {
            visible: btn.glyph.length > 0
            text: btn.glyph
            iconSize: btn.iconOnly ? CastStyle.typeTitle : CastStyle.typeLabel
            color: btn.fgColor
        }

        StyledText {
            visible: btn.text.length > 0
            Layout.fillWidth: true
            horizontalAlignment: btn.glyph.length === 0 ? Text.AlignHCenter : Text.AlignLeft
            elide: Text.ElideRight
            text: btn.text
            color: btn.fgColor
            font.family: CastStyle.fontMain
            font.pixelSize: CastStyle.typeMeta
            font.weight: CastStyle.weight((btn.primary || btn.activeChoice) ? Font.DemiBold : Font.Medium)
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: btn.enabledBtn
        cursorShape: btn.enabledBtn ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: btn.clicked()
    }
}
