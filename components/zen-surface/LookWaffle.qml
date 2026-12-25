import QtQuick
import qs.modules.common
import qs.modules.waffle.looks

// Waffle: its acrylic, in the canvas's colour. Mica and Solid are opaque, and a window behind them would show nothing.
FamilyLook {
    bar: Lattice.liquid ? "liquid" : "blur"
    base: Qt.alpha(Lattice.canvas, 1)
    ink: Lattice.text
    light: !Lattice.dark
    chosen: 1 - Lattice.veilStrength
    slackY: Config.options?.waffles?.bar?.bottom ?? true ? "bottom" : "top"
    edge: "WaffleEdge.qml"
}
