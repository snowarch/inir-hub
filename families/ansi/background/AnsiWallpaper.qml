import QtQuick
import qs.modules.ansi.style

// The desktop's wallpaper written in the look's cells, on the grid the panes stand on: whatever the shared desktop draws
// (a picture, its transition, a preview, a video or a GIF) goes through it. At rest it is one kept texture; a video costs
// one capture and one pass for each frame it decodes.
Item {
    id: root

    // Background's wallpaper container: hidden from the scene, and drawn here.
    property Item source: null
    property string picture: ""
    property bool live: false
    readonly property Item texture: cache
    // The cells changed: the glass that copies them follows.
    signal shown()

    TPicture {
        id: written
        anchors.fill: parent
        from: root.source
        kind: Tui.wallpaper
        grain: Tui.wallpaperGrain
        answers: false
        onKindChanged: root.shown()
        onGrainChanged: root.shown()
        onColoursChanged: root.shown()
        onGroundChanged: root.shown()
        onInkChanged: root.shown()
    }
    ShaderEffectSource {
        id: cache
        anchors.fill: parent
        sourceItem: written
        hideSource: !root.live
        visible: !root.live
        live: !root.live
    }
}
