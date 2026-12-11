pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common.functions
import qs.modules.common.widgets

// iRiS's round badge: a glyph in the accent on a disc tinted with it, as the native faces mark their empty states.
Rectangle {
    id: badge

    required property var w
    property string glyph: "auto_awesome"
    property color tint: badge.w.colAccent
    property real size: Math.round(28 * badge.w.scaleFactor)

    implicitWidth: badge.size
    implicitHeight: badge.size
    radius: width / 2
    color: ColorUtils.applyAlpha(badge.tint, 0.20)

    MaterialSymbol {
        anchors.centerIn: parent
        text: badge.glyph
        iconSize: Math.round(badge.size * 0.52)
        color: badge.tint
    }
}
