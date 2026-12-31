import QtQuick
import qs.modules.common.functions
import qs.modules.waffle.looks

// The lock writes in white over the wallpaper in both schemes: by day its veils, plates and field come from the dark
// palette, by night they are the desktop's own.
QtObject {
    readonly property QtObject night: Looks.darkColors
    readonly property color bg0Opaque: Looks.dark ? Looks.colors.bg0Opaque : night.bg0
    readonly property color bg0: Looks.dark ? Looks.colors.bg0 : night.bg0
    readonly property color bg1Base: Looks.dark ? Looks.colors.bg1Base : night.bg1Base
    readonly property color bg1Hover: Looks.dark ? Looks.colors.bg1Hover : Qt.tint(night.bg1Base, Qt.alpha(night.fg, 0.08))
    readonly property color bg1Active: Looks.dark ? Looks.colors.bg1Active : Qt.tint(night.bg1Base, Qt.alpha(night.fg, 0.04))
    readonly property color bg1Border: Looks.dark ? Looks.colors.bg1Border : night.bg0Border
    readonly property color bg2Base: Looks.dark ? Looks.colors.bg2Base : night.bg2Base
    readonly property color bg2Hover: Looks.dark ? Looks.colors.bg2Hover : Qt.tint(night.bg2Base, Qt.alpha(night.fg, 0.08))
    readonly property color bg2Active: Looks.dark ? Looks.colors.bg2Active : Qt.tint(night.bg2Base, Qt.alpha(night.fg, 0.04))
    readonly property color subfg: Looks.dark ? Looks.colors.subfg : night.subfg
    readonly property color inputBg: Looks.dark ? Looks.colors.inputBg : night.inputBg
    readonly property color accentUnfocused: Looks.dark ? Looks.colors.accentUnfocused : night.accentUnfocused
    readonly property color danger: Looks.dark ? Looks.colors.danger : ColorUtils.ensureReadable(Looks.colors.danger, night.bg1Base, 4.5)
}
