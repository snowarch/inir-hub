import QtQuick
import QtQuick.Shapes
import qs.modules.iris.style
import "../components"

// Umbra's picture in Settings › Design, its poster in its own colours whatever Design is on (a Design shows what it
// is): a sphere of light seen from behind, an eclipse over its top, and in front of it a wire frame where a woven funnel
// of matter twists down, flares into a skirt of points and falls apart as dust into the light; the poster's small
// print in the corners, as on an exhibition sheet.
Rectangle {
    id: root
    readonly property real u: height / 100
    readonly property color paper: "#030303" // iris-literal: Umbra's black, its own in its picture
    readonly property color lead: "#ece8e1" // iris-literal: the poster's print
    readonly property color small: "#8f8b85" // iris-literal: the poster's small print
    readonly property color faint: "#55524e" // iris-literal: rules and dots
    readonly property real frameWidth: 30 * root.u
    color: root.paper
    clip: true

    component Print: Text {
        color: root.small
        font.family: IrisStyle.fontMono
        font.pixelSize: Math.max(5, 1.55 * root.u)
        font.letterSpacing: 0.18 * root.u
        lineHeight: 1.25
    }
    component Dots: Grid {
        id: grid
        property int count: 12
        spacing: 1.1 * root.u
        Repeater {
            model: grid.count
            Rectangle {
                required property int index
                width: Math.max(1, 0.38 * root.u); height: width
                color: index % 5 === 2 ? root.lead : root.faint
            }
        }
    }

    // A haze from the upper right, so the black is never flat.
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: root.width * 0.92; centerY: -10 * root.u
                centerRadius: root.width * 0.75
                focalX: centerX; focalY: centerY
                GradientStop { position: 0; color: "#2a2a2c" } // iris-literal: the haze
                GradientStop { position: 0.55; color: "#0d0d0e" } // iris-literal: the haze thinning
                GradientStop { position: 1; color: "#00030303" } // iris-literal: into the black
            }
            startX: 0; startY: 0
            PathLine { x: root.width; y: 0 }
            PathLine { x: root.width; y: root.height }
            PathLine { x: 0; y: root.height }
            PathLine { x: 0; y: 0 }
        }
    }

    UmbraOrb {
        width: 74 * root.u
        height: width
        x: (root.width - width) / 2
        y: 64 * root.u - height / 2
    }
    UmbraCloud {
        anchors.fill: parent
        frame: Qt.rect(0.5 - root.frameWidth / root.width / 2, 0.06, root.frameWidth / root.width, 0.88)
        density: root.height >= 400 ? 1 : 0.45
    }
    Image {
        anchors.fill: parent
        source: Qt.resolvedUrl("../assets/grain.png")
        fillMode: Image.Tile
        opacity: 0.14
        smooth: false
    }

    // The small print: a heading and its note at the upper left, an index at the upper right, the name below.
    Column {
        x: 5 * root.u; y: 6 * root.u
        spacing: 1.6 * root.u
        Print { text: "IRIS DESIGN  /  UMBRA"; color: root.lead; font.pixelSize: Math.max(6, 2 * root.u) }
        Rectangle { width: 9 * root.u; height: Math.max(1, 0.18 * root.u); color: root.faint }
        Print { text: "A SPHERE OF LIGHT SEEN FROM BEHIND.\nMATTER FALLS THROUGH THE FRAME,\nBREAKS, AND IS LIT ON ITS WAY DOWN." }
        Dots { columns: 6; count: 18 }
    }
    Column {
        anchors.right: parent.right; anchors.rightMargin: 5 * root.u
        y: 6 * root.u
        spacing: 1.6 * root.u
        Print { anchors.right: parent.right; horizontalAlignment: Text.AlignRight; text: "N°  01\nLIGHT\nMATTER\nDUST" }
        Dots { anchors.right: parent.right; columns: 3; count: 15 }
    }
    Column {
        x: 5 * root.u
        anchors.bottom: parent.bottom; anchors.bottomMargin: 5 * root.u
        spacing: 0.4 * root.u
        Print { text: "CORONA  →  ECLIPSE  →  DUST" }
        Text {
            text: "umbra"
            color: root.lead
            font.family: IrisStyle.fontRead; font.weight: Font.DemiBold; font.pixelSize: 15 * root.u
            font.letterSpacing: -0.6 * root.u
        }
    }
    Print {
        anchors.right: parent.right; anchors.rightMargin: 5 * root.u
        anchors.bottom: parent.bottom; anchors.bottomMargin: 5.6 * root.u
        horizontalAlignment: Text.AlignRight
        text: "FIG. 1\nTHE LIGHT BEHIND THE THING"
    }
}
