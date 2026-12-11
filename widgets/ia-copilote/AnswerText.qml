pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common.functions

// An answer's Markdown in the widget's inks; a style sets the ink, the size and the family it wants.
MarkdownBlock {
    id: text

    required property var w
    property color ink: text.w.surfaceInk
    property int size: text.w.typeLabel

    textColor: text.ink
    textMutedColor: ColorUtils.applyAlpha(text.ink, 0.72)
    accentColor: text.w.colAccent
    bgBlockColor: ColorUtils.applyAlpha(text.ink, 0.07)
    borderBlockColor: ColorUtils.applyAlpha(text.ink, 0.16)
    scaleFactor: text.w.scaleFactor
    baseFontSize: text.size
    fontFamily: text.w.effectiveFontFamily
    onCopyRequested: copied => text.w.copilotService.copyToClipboard(copied)
}
