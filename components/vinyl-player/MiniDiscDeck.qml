pragma ComponentBehavior: Bound

// Iconic late-90s/2000s Sony-inspired MiniDisc (MD) cartridge inside the 224x224 deck slot:
// translucent square shell with chamfered corner notch, spinning internal mini optical disc
// with spectral sheen peeking through, glossy album-art label (MD · 80), brushed-metal
// sliding shutter that opens slightly on Play to reveal an accent optical read-head LED,
// and a live 22-bar cava spectrum strip below.

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes
import qs.modules.common
import qs.modules.common.widgets
import "Spectrum.js" as Spectrum

Item {
    id: root

    property string artUrl: ""
    property bool spinning: false
    property real progress: 0
    property var points: []
    property real ceiling: 100
    property real bass: 0

    readonly property int specBars: 22
    readonly property var levels: Spectrum.levels(root.points, root.specBars, root.ceiling)
    readonly property real shellRadius: Skin.ansi ? 0 : 9

    // Soft bass-reactive glow behind the translucent cartridge (disabled in ANSi)
    Rectangle {
        anchors.centerIn: cartridge
        width: cartridge.width
        height: cartridge.height
        radius: root.shellRadius
        color: Skin.ansi ? "transparent" : Skin.accent
        visible: !Skin.ansi
        layer.enabled: root.visible && !Skin.ansi
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Skin.accent
            shadowBlur: 1
            blurMax: 38
            shadowScale: 1.03 + 0.1 * root.bass
            shadowOpacity: 0.22 + 0.62 * root.bass
        }
    }

    // Square translucent MiniDisc cartridge body (186 x 182)
    Item {
        id: cartridge
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round((parent.height - height - 26) / 2)
        width: 186
        height: 180

        // Chamfered translucent polycarbonate shell (top-right corner notch like real MD)
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: Qt.alpha(Skin.record, Skin.ansi ? 1.0 : 0.88)
                strokeColor: Skin.ansi ? Skin.accent : Qt.alpha(Skin.text, 0.34)
                strokeWidth: Skin.ansi ? Skin.ansiStroke : 1.5
                startX: 8; startY: 1
                PathLine { x: cartridge.width - 18; y: 1 }
                PathLine { x: cartridge.width - 1; y: 18 }
                PathLine { x: cartridge.width - 1; y: cartridge.height - 8 }
                PathLine { x: cartridge.width - 8; y: cartridge.height - 1 }
                PathLine { x: 8; y: cartridge.height - 1 }
                PathLine { x: 1; y: cartridge.height - 8 }
                PathLine { x: 1; y: 8 }
                PathLine { x: 8; y: 1 }
            }
        }

        // Subtle inner translucent plastic frame bevel
        Rectangle {
            anchors.fill: parent
            anchors.margins: 5
            radius: Skin.ansi ? 0 : 5
            color: "transparent"
            border.width: 1
            border.color: Qt.alpha(Skin.text, 0.12)
        }

        // Spinning internal mini optical disc peeking behind the translucent shell
        Item {
            id: internalDisc
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: 8
            width: 146
            height: 146
            clip: true

            Item {
                id: miniPlatter
                anchors.fill: parent

                RotationAnimator on rotation {
                    from: miniPlatter.rotation
                    to: miniPlatter.rotation + 360
                    duration: 5200
                    loops: Animation.Infinite
                    running: root.spinning && root.visible
                }

                // Metallic mini-disc surface
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Qt.alpha(Skin.recordGroove, 0.72)
                    border.width: 1.5
                    border.color: Qt.alpha(Skin.text, 0.32)
                }

                // Spectral diffraction arcs on the internal optical disc
                Repeater {
                    model: 6
                    Rectangle {
                        required property int index
                        anchors.centerIn: parent
                        width: miniPlatter.width * (0.90 - index * 0.10)
                        height: width
                        radius: width / 2
                        color: "transparent"
                        border.width: 1.5
                        border.color: Skin.ansi
                            ? Qt.alpha(Skin.accent, 0.35)
                            : Qt.hsla((0.50 + index * 0.09) % 1.0, 0.72, 0.66, 0.28 + 0.14 * root.bass)
                    }
                }

                // Magnetic steel clamping hub at center
                Rectangle {
                    anchors.centerIn: parent
                    width: 44
                    height: 44
                    radius: width / 2
                    color: Skin.plate
                    border.width: 1.5
                    border.color: Qt.alpha(Skin.accent, 0.65)

                    Rectangle {
                        anchors.centerIn: parent
                        width: 14
                        height: 14
                        radius: width / 2
                        color: Skin.recordGroove
                        border.width: 1
                        border.color: Qt.alpha(Skin.text, 0.45)
                    }
                }
            }
        }

        // Top directional insert arrow ▲ & MD capacity stamp
        Row {
            anchors.top: parent.top
            anchors.topMargin: 5
            anchors.left: parent.left
            anchors.leftMargin: 12
            spacing: 6

            Text {
                text: "▲"
                textFormat: Text.PlainText
                color: Skin.accent
                font.family: Skin.fontNumbers
                font.pixelSize: Math.max(8, Math.round(Appearance.font.pixelSize.smallest * 0.8))
                renderType: Text.NativeRendering
            }
            Text {
                text: "MINIDISC · 80"
                textFormat: Text.PlainText
                color: Qt.alpha(Skin.text, 0.72)
                font.family: Skin.fontNumbers
                font.pixelSize: Math.max(8, Math.round(Appearance.font.pixelSize.smallest * 0.78))
                font.weight: Font.Bold
                renderType: Text.NativeRendering
            }
        }

        // Left printed glossy album-art label (leaves right side clear for shutter & peeking disc)
        Item {
            id: mdLabel
            x: 10
            y: 22
            width: 118
            height: cartridge.height - 32

            Rectangle {
                id: mdLabelMask
                anchors.fill: parent
                radius: Skin.ansi ? 0 : 5
                visible: false
                layer.enabled: true
            }

            Image {
                id: mdArt
                anchors.fill: parent
                source: root.artUrl
                visible: false
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                sourceSize: Qt.size(width * 2, height * 2)
            }

            MultiEffect {
                anchors.fill: parent
                visible: mdArt.status === Image.Ready
                source: mdArt
                maskEnabled: true
                maskSource: mdLabelMask
            }

            Rectangle {
                anchors.fill: parent
                visible: mdArt.status !== Image.Ready
                radius: Skin.ansi ? 0 : 5
                color: Skin.plate
                MaterialSymbol {
                    anchors.centerIn: parent
                    text: "music_note"
                    iconSize: 32
                    color: Skin.subtext
                }
            }

            // Bottom MD branding strip over artwork
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 24
                radius: Skin.ansi ? 0 : 5
                color: Qt.alpha(Skin.recordGroove, 0.84)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 6
                    anchors.rightMargin: 6
                    spacing: 4

                    Rectangle {
                        implicitWidth: 20
                        implicitHeight: 13
                        radius: Skin.ansi ? 0 : 2
                        color: Skin.accent
                        Text {
                            anchors.centerIn: parent
                            text: "MD"
                            textFormat: Text.PlainText
                            color: Skin.accentInk
                            font.family: Skin.fontNumbers
                            font.pixelSize: Math.max(7, Math.round(Appearance.font.pixelSize.smallest * 0.72))
                            font.weight: Font.Bold
                            renderType: Text.NativeRendering
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: "ATRAC · HI-MD"
                        textFormat: Text.PlainText
                        color: Skin.subtext
                        font.family: Skin.fontNumbers
                        font.pixelSize: Math.max(7, Math.round(Appearance.font.pixelSize.smallest * 0.7))
                        font.weight: Font.DemiBold
                        renderType: Text.NativeRendering
                    }
                }
            }

            // Subtle diagonal specular gloss over printed MD sticker
            Rectangle {
                visible: !Skin.ansi
                anchors.fill: parent
                radius: 5
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: Qt.alpha(Skin.text, 0.14) }
                    GradientStop { position: 0.35; color: "transparent" }
                    GradientStop { position: 1.0; color: Qt.alpha(Skin.recordGroove, 0.14) }
                }
            }

            // Crisp specular frame on printed label
            Rectangle {
                anchors.fill: parent
                radius: Skin.ansi ? 0 : 5
                color: "transparent"
                border.width: 1
                border.color: Skin.ansi ? Skin.outline : Qt.alpha(Skin.text, 0.28)
            }
        }

        // Recessed shutter track on right edge (keeps sliding shutter flush within cartridge silhouette!)
        Item {
            id: shutterTrack
            x: cartridge.width - 46
            y: 30
            width: 44
            height: 120
            clip: true

            // Exposed optical laser read-head cavity behind shutter
            Rectangle {
                anchors.fill: parent
                anchors.margins: 2
                radius: Skin.ansi ? 0 : 3
                color: Skin.recordGroove
                border.width: 1
                border.color: Qt.alpha(Skin.accent, root.spinning ? (0.65 + 0.35 * root.bass) : 0.28)

                // Optical guide rail
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.topMargin: 8
                    anchors.bottomMargin: 8
                    width: 2
                    color: Qt.alpha(Skin.text, 0.18)
                }

                // Glowing optical pickup laser sled tracking playback progress
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 10 + Math.max(0, Math.min(1, root.progress)) * (parent.height - 26)
                    width: 20
                    height: 7
                    radius: Skin.ansi ? 0 : 3
                    color: root.spinning ? Skin.accent : Skin.subtext
                    opacity: root.spinning ? (0.75 + 0.25 * root.bass) : 0.35
                }
            }

            // Brushed-metal sliding MiniDisc shutter door (slides smoothly aside inside track on Play!)
            Rectangle {
                id: shutter
                x: root.spinning ? 26 : 1
                y: 1
                width: 42
                height: parent.height - 2
                radius: Skin.ansi ? 0 : 3
                border.width: 1
                border.color: Skin.ansi ? Skin.accent : Qt.alpha(Skin.text, 0.45)

                Behavior on x {
                    enabled: Appearance.animationsEnabled
                    NumberAnimation { duration: 420; easing.type: Easing.OutCubic }
                }

                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.alpha(Skin.text, 0.24) }
                    GradientStop { position: 0.35; color: Skin.plate }
                    GradientStop { position: 0.65; color: Qt.alpha(Skin.text, 0.16) }
                    GradientStop { position: 1.0; color: Skin.record }
                }

                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: 10
                    spacing: 3
                    Repeater {
                        model: 4
                        Rectangle { width: 20; height: 1.5; color: Qt.alpha(Skin.text, 0.38) }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: "MD"
                    textFormat: Text.PlainText
                    rotation: 90
                    color: Skin.text
                    opacity: 0.72
                    font.family: Skin.fontNumbers
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    font.weight: Font.Bold
                    renderType: Text.NativeRendering
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 10
                    width: 6
                    height: 6
                    radius: Skin.ansi ? 0 : 3
                    color: root.spinning ? Skin.accent : Qt.alpha(Skin.subtext, 0.4)
                }
            }
        }
    }

    // Live 22-bar cava spectrum readout below the MiniDisc cartridge
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: cartridge.bottom
        anchors.topMargin: 8
        spacing: 3
        height: 18

        Repeater {
            model: root.specBars
            Item {
                id: barWrap
                required property int index
                readonly property real lvl: root.levels[barWrap.index] || 0
                width: 5
                height: 18

                Rectangle {
                    id: colFill
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 3 + 13 * barWrap.lvl
                    radius: Skin.ansi ? 0 : width / 2
                    color: Skin.accent
                    opacity: 0.38 + 0.62 * barWrap.lvl
                    Behavior on height { NumberAnimation { duration: 90 } }
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: Math.max(0, barWrap.height - colFill.height - 2)
                    width: parent.width
                    height: 1.5
                    color: Skin.text
                    opacity: barWrap.lvl > 0.08 ? 0.75 : 0.15
                }
            }
        }
    }
}
