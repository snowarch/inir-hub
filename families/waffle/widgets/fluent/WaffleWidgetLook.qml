import QtQuick
import qs.modules.shared.background.widgets
import qs.modules.waffle.looks

WidgetLook {
    density: 1
    function cardRadius(widget: var): real { return Looks.radius.large }
    function controlRadius(widget: var): real { return Looks.radius.medium }
    function plateColor(widget: var): color { return Looks.colors.bg0Opaque }
    cardInset: Looks.dp(14)
    rowRadius: Looks.radius.medium
    controlInk: Looks.colors.fg
    quietInk: Qt.alpha(Looks.colors.fg, 0.7)
    valueInk: Looks.colors.fg
    restBackdrop: Looks.colors.bg0Opaque
    inkLight: "#fafaff"
    inkDark: "#151820"
    feedbackDuration: Looks.effectiveDuration(120)
    softDepth: false
    tileDepth: false
    function bodyFamily(widget: var): string { return Looks.font.family.ui }
    function numbersFamily(widget: var): string { return Looks.font.family.ui }
    function titleFamily(widget: var): string { return Looks.font.family.ui }
    function plateByDefault(widget: var): bool { return !widget.bare || Boolean(widget.familyFaced) }
    function plated(widget: var): bool { return widget.showBackground }
    function blurAvailable(widget: var): bool { return false }
}
