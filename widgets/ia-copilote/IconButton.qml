pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

// A round icon button in the widget's inks, as the native widgets draw theirs (RippleButton).
RippleButton {
    id: button

    required property var w
    property string glyph: ""
    property string tip: ""
    property bool on: false
    property color tint: button.w.colAccent
    property color ink: button.w.surfaceInk
    property real size: Math.round(26 * button.w.scaleFactor)
    property var run: null

    implicitWidth: button.size
    implicitHeight: button.size
    buttonRadius: button.w.radiusControl
    colBackground: button.on ? ColorUtils.applyAlpha(button.tint, 0.18) : "transparent"
    colBackgroundHover: ColorUtils.applyAlpha(button.on ? button.tint : button.ink, button.on ? 0.26 : 0.10)
    colRipple: ColorUtils.applyAlpha(button.ink, 0.16)
    downAction: () => { if (typeof button.run === "function") button.run() }

    contentItem: MaterialSymbol {
        anchors.centerIn: parent
        text: button.glyph
        iconSize: Math.round(button.size * 0.58)
        color: button.on ? button.tint : button.ink
    }
    StyledToolTip { text: button.tip }
}
