pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common.functions
import qs.modules.common.widgets

// Prism's labels: small, spaced capitals in the quiet ink.
StyledText {
    id: caps

    required property var w

    font.family: caps.w.effectiveFontFamily
    font.pixelSize: Math.round(caps.w.typeFootnote * 0.9 * caps.w.scaleFactor)
    font.letterSpacing: Math.round(1.6 * caps.w.scaleFactor)
    font.weight: Font.DemiBold
    font.capitalization: Font.AllUppercase
    color: ColorUtils.applyAlpha(caps.w.surfaceInk, 0.5)
    elide: Text.ElideRight
}
