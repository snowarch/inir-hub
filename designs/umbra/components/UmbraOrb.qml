import QtQuick
import QtQuick.Shapes

// Umbra's sphere of light, as in its poster: a body lit from behind. An eclipse fills the top of the disc under a thin
// white crescent; below it the light runs from deep blue through sky and lilac to pink and leaves the rim as a warm
// corona that bleeds into the black around it. Every part is a gradient, so it stays soft at a Dock's size and at a
// poster's and costs nothing at rest. With `mono` it is only the rim and the crescent, in `ink` (a lit tile's mark).
Item {
    id: root
    property bool mono: false
    property color ink: "#ffffff" // iris-literal: the ink when a host asks for one colour
    // 0 to 1: how far the corona reaches past the disc (a mark keeps it short so the disc fills its box).
    property real bloom: 1
    readonly property real reach: 1.05 + 0.2 * root.bloom
    readonly property real r: 0.5 * Math.min(root.width, root.height) / root.reach
    readonly property real cx: root.width / 2
    readonly property real cy: root.height / 2
    function inked(a: real, warm: color): color { return root.mono ? Qt.alpha(root.ink, a) : warm }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        // The body: blue, sky, lilac and pink toward the warm lower rim (its top is the eclipse's).
        ShapePath {
            strokeWidth: -1
            strokeColor: "transparent"
            fillGradient: root.mono ? clear : body
            PathAngleArc {
                centerX: root.cx; centerY: root.cy
                radiusX: root.r; radiusY: radiusX
                startAngle: 0; sweepAngle: 360
            }
        }

        // The eclipse: a dark body a little above the disc's centre swallows its upper half, its edge soft.
        ShapePath {
            strokeWidth: -1
            strokeColor: "transparent"
            fillGradient: root.mono ? clear : eclipse
            PathAngleArc {
                centerX: root.cx; centerY: root.cy - 0.36 * root.r
                radiusX: root.r * 0.74; radiusY: radiusX
                startAngle: 0; sweepAngle: 360
            }
        }

        // The edge: inside the rim the light turns white-gold, at the rim orange, and leaves it as a red corona that
        // fades into the black. One gradient over the body's own edge, so the disc never shows a drawn line.
        ShapePath {
            strokeWidth: -1
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: root.cx; centerY: root.cy + 0.02 * root.r
                centerRadius: root.r * root.reach
                focalX: centerX; focalY: centerY
                focalRadius: 0
                GradientStop { position: 0.74 / root.reach; color: root.inked(0, "#00ffe8c8") } // iris-literal: clear inside
                GradientStop { position: 0.86 / root.reach; color: root.inked(0.1, "#38ffeed6") } // iris-literal: the light whitens
                GradientStop { position: 0.94 / root.reach; color: root.inked(0.55, "#c4ffd896") } // iris-literal: white-gold
                GradientStop { position: 0.99 / root.reach; color: root.inked(1, "#ffffa050") } // iris-literal: the rim's orange
                GradientStop { position: 1.03 / root.reach; color: root.inked(0.7, "#f0ff6526") } // iris-literal: corona
                GradientStop { position: Math.min(0.995, 1.08 / root.reach); color: root.inked(0.25, "#96e2400e") } // iris-literal: corona
                GradientStop { position: Math.min(0.997, 1.16 / root.reach); color: root.inked(0.06, "#30a82a08") } // iris-literal: corona's last
                GradientStop { position: 1; color: "#00000000" } // iris-literal: the black it fades into
            }
            PathAngleArc {
                centerX: root.cx; centerY: root.cy
                radiusX: root.r * root.reach; radiusY: radiusX
                startAngle: 0; sweepAngle: 360
            }
        }

        // The crescent's glow, wide and faint, then the crescent: a thread of white light along the top edge.
        ShapePath {
            strokeWidth: Math.max(2, 0.14 * root.r)
            capStyle: ShapePath.RoundCap
            fillColor: "transparent"
            strokeGradient: LinearGradient {
                x1: root.cx - root.r; y1: 0
                x2: root.cx + root.r; y2: 0
                GradientStop { position: 0.18; color: root.inked(0, "#00ff9a50") } // iris-literal: glow end
                GradientStop { position: 0.5; color: root.inked(0.25, "#3cffe2c4") } // iris-literal: crescent glow
                GradientStop { position: 0.82; color: root.inked(0, "#00ff9a50") } // iris-literal: glow end
            }
            PathAngleArc {
                centerX: root.cx; centerY: root.cy + 0.04 * root.r
                radiusX: root.r * 0.9; radiusY: root.r * 0.9
                startAngle: 208; sweepAngle: 124
            }
        }
        ShapePath {
            strokeWidth: Math.max(1, 0.035 * root.r)
            capStyle: ShapePath.RoundCap
            fillColor: "transparent"
            strokeGradient: LinearGradient {
                x1: root.cx - root.r; y1: 0
                x2: root.cx + root.r; y2: 0
                GradientStop { position: 0.1; color: root.inked(0, "#00ff8a3c") } // iris-literal: crescent end
                GradientStop { position: 0.3; color: root.inked(0.85, "#e8ffbe82") } // iris-literal: crescent, warm
                GradientStop { position: 0.5; color: root.inked(1, "#fffff8ee") } // iris-literal: crescent's white
                GradientStop { position: 0.7; color: root.inked(0.85, "#e8ffbe82") } // iris-literal: crescent, warm
                GradientStop { position: 0.9; color: root.inked(0, "#00ff8a3c") } // iris-literal: crescent end
            }
            PathAngleArc {
                centerX: root.cx; centerY: root.cy + 0.04 * root.r
                radiusX: root.r * 0.93; radiusY: root.r * 0.93
                startAngle: 200; sweepAngle: 140
            }
        }
    }

    LinearGradient {
        id: clear
        GradientStop { position: 0; color: "#00000000" } // iris-literal: nothing (mono)
        GradientStop { position: 1; color: "#00000000" } // iris-literal: nothing (mono)
    }
    LinearGradient {
        id: body
        x1: 0; y1: root.cy - root.r
        x2: 0; y2: root.cy + root.r
        GradientStop { position: 0; color: "#2c1208" } // iris-literal: the warm top edge
        GradientStop { position: 0.3; color: "#05061a" } // iris-literal: night blue
        GradientStop { position: 0.42; color: "#0b2584" } // iris-literal: deep blue
        GradientStop { position: 0.51; color: "#1d5ae0" } // iris-literal: blue
        GradientStop { position: 0.6; color: "#48a4ea" } // iris-literal: sky
        GradientStop { position: 0.69; color: "#a9c8ef" } // iris-literal: pale sky
        GradientStop { position: 0.78; color: "#d5bdf0" } // iris-literal: lilac
        GradientStop { position: 0.86; color: "#f2b5de" } // iris-literal: pink
        GradientStop { position: 0.93; color: "#ffa088" } // iris-literal: salmon
        GradientStop { position: 1; color: "#ff6a30" } // iris-literal: the warm lower rim
    }
    RadialGradient {
        id: eclipse
        centerX: root.cx; centerY: root.cy - 0.36 * root.r
        centerRadius: root.r * 0.74
        focalX: centerX; focalY: centerY - 0.1 * root.r
        focalRadius: 0
        GradientStop { position: 0; color: "#f8030206" } // iris-literal: the eclipse
        GradientStop { position: 0.6; color: "#e4050410" } // iris-literal: the eclipse
        GradientStop { position: 0.85; color: "#60080618" } // iris-literal: the eclipse's soft edge
        GradientStop { position: 1; color: "#00080618" } // iris-literal: clear
    }
}
