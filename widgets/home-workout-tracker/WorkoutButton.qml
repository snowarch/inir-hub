pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

// Native button input with a reference-card logical design grid. Scale once;
// the compositor/Qt separately scales to physical pixels at the output DPR.
Button {
    id: btn
    required property string label
    property string glyph: ""
    property bool showLabel: btn.glyph.length === 0
    property bool compact: false
    property real scaleFactor: 1
    property color ink: Appearance.colors.colOnLayer1
    property color accent: Appearance.colors.colPrimary
    property color backdrop: Appearance.colors.colLayer1
    property bool selected: false
    property string labelFamily: Appearance.font.family.main
    property int labelSize: btn.compact ? 10 : 11
    property int glyphSize: btn.compact ? 17 : 15
    property real maxLabelWidth: 10000
    property int labelWeight: Font.DemiBold
    property real buttonWidth: 0
    property real buttonHeight: btn.compact ? 26 : 33
    readonly property color pressTint: btn.selected ? btn.accent : btn.ink
    readonly property color pressFace: ColorUtils.mix(Qt.rgba(btn.backdrop.r, btn.backdrop.g, btn.backdrop.b, 1), Qt.rgba(btn.pressTint.r, btn.pressTint.g, btn.pressTint.b, 1), 0.69)
    readonly property color foreground: btn.down ? ColorUtils.ensureReadable(btn.ink, btn.pressFace, 4.5) : btn.ink
    implicitHeight: Math.round(buttonHeight * scaleFactor)
    implicitWidth: buttonWidth > 0 ? Math.round(buttonWidth * scaleFactor) : Math.max(implicitHeight, contentItem.implicitWidth + Math.round(14 * scaleFactor))
    padding: 0
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    autoRepeat: false
    // Qt can receive paired autorepeat release/press events on some backends.
    Keys.priority: Keys.BeforeItem
    Keys.onPressed: event => { event.accepted = event.isAutoRepeat && [Qt.Key_Space, Qt.Key_Return, Qt.Key_Enter].includes(event.key) }
    Keys.onReleased: event => { event.accepted = event.isAutoRepeat && [Qt.Key_Space, Qt.Key_Return, Qt.Key_Enter].includes(event.key) }
    opacity: enabled ? 1 : 0.45
    Accessible.name: btn.label
    background: Rectangle {
        radius: Math.round((btn.compact ? 8 : 10) * btn.scaleFactor)
        color: btn.down ? btn.pressFace : ColorUtils.applyAlpha(btn.selected ? btn.accent : btn.ink,
            btn.hovered ? (btn.selected ? 0.22 : 0.14) : btn.selected ? 0.12 : 0.06)
        border.width: btn.visualFocus ? 2 : 1
        border.color: btn.visualFocus ? ColorUtils.ensureReadable(btn.accent, btn.backdrop, 3.0) : btn.down
            ? ColorUtils.ensureReadable(btn.accent, btn.pressFace, 3.0) : btn.hovered || btn.selected
            ? ColorUtils.applyAlpha(btn.accent, btn.hovered ? 0.38 : 0.19) : ColorUtils.applyAlpha(btn.ink, 0.14)
    }
    contentItem: Item {
        implicitWidth: inner.implicitWidth
        implicitHeight: btn.implicitHeight
        Row {
            id: inner
            anchors.centerIn: parent
            spacing: Math.round(3 * btn.scaleFactor)
            MaterialSymbol {
                anchors.verticalCenter: parent.verticalCenter
                visible: btn.glyph.length > 0
                text: btn.glyph
                iconSize: Math.round(btn.glyphSize * btn.scaleFactor)
                color: btn.down ? btn.foreground : btn.glyph === "history" ? btn.accent : ColorUtils.applyAlpha(btn.foreground, 0.72)
            }
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                visible: btn.showLabel
                color: btn.foreground
                textFormat: Text.PlainText
                text: btn.label
                width: Math.min(implicitWidth,btn.maxLabelWidth)
                elide: Text.ElideRight
                font.family: btn.labelFamily
                font.pixelSize: Math.round(btn.labelSize * btn.scaleFactor)
                font.weight: btn.labelWeight
            }
        }
    }
}
