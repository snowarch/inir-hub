import QtQuick
import qs.modules.common.widgets
import qs.modules.iris.prism.core
import qs.modules.iris.style

// Prism's drawings made of light: a glyph lit from inside in the desktop's own colours (LitGlyph), over the night in the
// dark schemes and as ink on paper in the light ones. A card's small well keeps the night in every scheme (`night`).
LitGlyph {
    property bool night: false
    // Over the page itself: light alone, no ground of its own.
    property bool bare: false
    readonly property var colours: PrismTheme.artSources
    paper: PrismTheme.light && !night
    interactive: true
    apart: bare ? 0.64 : 0.8
    ground: bare ? "transparent" : paper ? PrismTheme.paperLight : PrismTheme.night
    tint: colours[0]
    warmth: colours[1]
    pale: IrisStyle.oklch(0.9, 0.05, IrisStyle.oklchHue(colours[2]))
    motion: PrismTheme.motion
}
