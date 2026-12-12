import QtQuick
import qs.modules.iris.components
import qs.modules.iris.prism.core

// A page wears the light directly. A small well keeps its night even on paper.
IrisLight {
    property bool night: false
    property bool bare: false
    surface: "settings"
    paper: PrismTheme.light && !night
    responsive: bare
    apart: bare ? 0.76 : 0.8
    ground: bare ? "transparent" : paper ? PrismTheme.paperLight : PrismTheme.night
}
