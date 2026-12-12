import QtQuick
import qs.modules.iris.style
import "../components"

// The Umbra insignia: its sphere of light, the corona kept short so the disc fills the mark, in the Dock and wherever
// iRiS shows its mark. A host that asks for a colour other than the accent (a lit tile's ink) gets the rim and the
// crescent in that colour, the body left clear.
Item {
    id: root
    property Item host: null
    property color ink: !root.host || Qt.colorEqual(root.host.color, IrisStyle.accent) ? IrisStyle.text : root.host.color
    readonly property bool mono: !!root.host && !Qt.colorEqual(root.host.color, IrisStyle.accent)

    UmbraOrb {
        anchors.centerIn: parent
        width: Math.min(root.width, root.height)
        height: width
        bloom: 0.25
        mono: root.mono
        ink: root.ink
    }
}
