pragma ComponentBehavior: Bound

// Hi-fi retro audio cassette visualization (inspired by TDK SA-X / Sony UX-Pro):
// molded shell with 3D plastic sheen, top write-protect notches, side grip ribs, 5 Phillips screws,
// retro 3-stripe album-art sticker (SIDE A · CrO2 · 90 · NR), panoramic smoked-glass tape window
// with calibrated scale + twin physics-synced 6-tooth gears + corner guide rollers, chamfered
// trapezoidal bottom tape-head bridge, and a live 24-bar peak-reactive cava spectrum below.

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

    readonly property int specBars: 24
    readonly property var levels: Spectrum.levels(root.points, root.specBars, root.ceiling)
    readonly property real clampedProgress: Math.max(0, Math.min(1, root.progress))
    readonly property real shellRadius: Skin.ansi ? 0 : 11

    // Soft bass-reactive halo behind cassette shell (disabled in ANSi)
    Rectangle {
        anchors.centerIn: shell
        width: shell.width
        height: shell.height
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
            shadowOpacity: 0.22 + 0.65 * root.bass
        }
    }

    // Molded hi-fi cassette outer chassis
    Rectangle {
        id: shell
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round((parent.height - height - 30) / 2)
        width: Math.min(parent.width - 4, 218)
        height: 144
        radius: root.shellRadius
        color: Skin.record
        border.width: Skin.ansi ? Skin.ansiStroke : 1.5
        border.color: Skin.ansi ? Skin.accent : Qt.alpha(Skin.text, 0.30)

        // Subtle molded top-to-bottom shell gradient sheen
        Rectangle {
            visible: !Skin.ansi
            anchors.fill: parent
            anchors.margins: 1.5
            radius: Math.max(0, root.shellRadius - 1)
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.alpha(Skin.text, 0.09) }
                GradientStop { position: 0.45; color: "transparent" }
                GradientStop { position: 1.0; color: Qt.alpha(Skin.recordGroove, 0.26) }
            }
        }

        // Top write-protect recess notches
        Rectangle {
            x: 24; y: 1
            width: 14; height: 3
            color: Skin.recordGroove
            border.width: 1; border.color: Qt.alpha(Skin.text, 0.20)
        }
        Rectangle {
            x: parent.width - 38; y: 1
            width: 14; height: 3
            color: Skin.recordGroove
            border.width: 1; border.color: Qt.alpha(Skin.text, 0.20)
        }

        // Tactile molded grip ribs on left & right shoulders
        Column {
            anchors.left: parent.left; anchors.leftMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Repeater {
                model: 6
                Rectangle { width: 4; height: 2; radius: Skin.ansi ? 0 : 1; color: Qt.alpha(Skin.text, 0.20) }
            }
        }
        Column {
            anchors.right: parent.right; anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Repeater {
                model: 6
                Rectangle { width: 4; height: 2; radius: Skin.ansi ? 0 : 1; color: Qt.alpha(Skin.text, 0.20) }
            }
        }

        // 5 Phillips cross-head screws (4 corners + authentic 5th center screw above bridge)
        Repeater {
            model: [
                { cx: 10, cy: 10 },
                { cx: shell.width - 10, cy: 10 },
                { cx: 10, cy: shell.height - 10 },
                { cx: shell.width - 10, cy: shell.height - 10 },
                { cx: shell.width / 2, cy: shell.height - 34 }
            ]
            Rectangle {
                required property var modelData
                x: modelData.cx - 3.5
                y: modelData.cy - 3.5
                width: 7
                height: 7
                radius: Skin.ansi ? 0 : 3.5
                color: Skin.recordGroove
                border.width: 1
                border.color: Qt.alpha(Skin.text, 0.34)

                Rectangle { anchors.centerIn: parent; width: 4; height: 1; color: Qt.alpha(Skin.text, 0.48) }
                Rectangle { anchors.centerIn: parent; width: 1; height: 4; color: Qt.alpha(Skin.text, 0.48) }
            }
        }

        // Printed album-art cassette label with retro racing stripes & panoramic tape window
        Item {
            id: labelArea
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 15
            anchors.rightMargin: 15
            anchors.topMargin: 11
            height: 92

            Rectangle {
                id: labelMask
                anchors.fill: parent
                radius: Skin.ansi ? 0 : 6
                visible: false
                layer.enabled: true
            }

            Image {
                id: labelArt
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
                visible: labelArt.status === Image.Ready
                source: labelArt
                maskEnabled: true
                maskSource: labelMask
            }

            Rectangle {
                anchors.fill: parent
                visible: labelArt.status !== Image.Ready
                radius: Skin.ansi ? 0 : 6
                color: Skin.plate
            }

            Rectangle {
                anchors.fill: parent
                radius: Skin.ansi ? 0 : 6
                color: Qt.alpha(Skin.recordGroove, 0.28)
            }

            // Retro hi-fi header band (SIDE A · 3 racing stripes · CrO2 90 · NR)
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: 24
                radius: Skin.ansi ? 0 : 6
                color: Qt.alpha(Skin.recordGroove, 0.86)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 6
                    anchors.rightMargin: 6
                    spacing: 5

                    Rectangle {
                        implicitWidth: 16
                        implicitHeight: 14
                        radius: Skin.ansi ? 0 : 2
                        color: Skin.accent
                        Text {
                            anchors.centerIn: parent
                            text: "A"
                            textFormat: Text.PlainText
                            color: Skin.accentInk
                            font.family: Skin.fontNumbers
                            font.pixelSize: Appearance.font.pixelSize.smallest
                            font.weight: Font.Bold
                            renderType: Text.NativeRendering
                        }
                    }

                    Column {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 2
                        Rectangle { width: parent.width; height: 2; color: Skin.accent; opacity: 0.92 }
                        Rectangle { width: parent.width; height: 1.5; color: Skin.secondLight; opacity: 0.72 }
                        Rectangle { width: parent.width; height: 1; color: Skin.thirdLight; opacity: 0.56 }
                    }

                    Text {
                        text: "CrO₂ 90"
                        textFormat: Text.PlainText
                        color: Skin.text
                        opacity: 0.86
                        font.family: Skin.fontNumbers
                        font.pixelSize: Math.max(8, Math.round(Appearance.font.pixelSize.smallest * 0.80))
                        font.weight: Font.DemiBold
                        renderType: Text.NativeRendering
                    }

                    Rectangle {
                        implicitWidth: 18
                        implicitHeight: 12
                        radius: Skin.ansi ? 0 : 2
                        color: "transparent"
                        border.width: 1
                        border.color: Qt.alpha(Skin.text, 0.42)
                        Text {
                            anchors.centerIn: parent
                            text: "NR"
                            textFormat: Text.PlainText
                            color: Skin.subtext
                            font.family: Skin.fontNumbers
                            font.pixelSize: Math.max(7, Math.round(Appearance.font.pixelSize.smallest * 0.68))
                            font.weight: Font.Bold
                            renderType: Text.NativeRendering
                        }
                    }
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: Skin.ansi ? 0 : 6
                color: "transparent"
                border.width: 1
                border.color: Skin.ansi ? Skin.outline : Qt.alpha(Skin.text, 0.26)
            }

            // Panoramic smoked-glass tape window with rollers, scale & twin reels
            Rectangle {
                id: tapeWindow
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 9
                width: parent.width - 22
                height: 50
                radius: Skin.ansi ? 0 : 25
                color: Qt.alpha(Skin.recordGroove, 0.95)
                border.width: 1.5
                border.color: Qt.alpha(Skin.accent, 0.58 + 0.34 * root.bass)
                clip: true

                component TapeReel: Item {
                    id: reel
                    property real packRatio: 0.5
                    property int spinDuration: 3000
                    width: 38
                    height: 38

                    // Multi-ring wound magnetic tape pack
                    Rectangle {
                        anchors.centerIn: parent
                        width: 24 + 24 * reel.packRatio
                        height: width
                        radius: width / 2
                        color: Qt.alpha(Skin.accent, 0.24)
                        border.width: 1.5
                        border.color: Qt.alpha(Skin.accent, 0.56)

                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.width * 0.82
                            height: width
                            radius: width / 2
                            color: "transparent"
                            border.width: 1
                            border.color: Qt.alpha(Skin.text, 0.16)
                        }
                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.width * 0.64
                            height: width
                            radius: width / 2
                            color: "transparent"
                            border.width: 1
                            border.color: Qt.alpha(Skin.text, 0.12)
                        }
                    }

                    // Spinning 6-tooth drive gear hub
                    Item {
                        id: hub
                        anchors.centerIn: parent
                        width: 24
                        height: 24

                        RotationAnimator on rotation {
                            from: hub.rotation
                            to: hub.rotation - 360
                            duration: reel.spinDuration
                            loops: Animation.Infinite
                            running: root.spinning && root.visible
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            color: Skin.record
                            border.width: 1.5
                            border.color: Skin.text
                        }

                        Repeater {
                            model: 6
                            Item {
                                required property int index
                                anchors.fill: parent
                                rotation: index * 60
                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 1.5
                                    width: 2.5
                                    height: 6
                                    color: Skin.accent
                                }
                            }
                        }

                        Rectangle {
                            anchors.centerIn: parent
                            width: 9
                            height: 9
                            radius: width / 2
                            color: Skin.recordGroove
                            border.width: 1
                            border.color: Qt.alpha(Skin.text, 0.42)
                        }
                    }
                }

                // Visible magnetic tape path between spools
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: leftReel.horizontalCenter
                    anchors.right: rightReel.horizontalCenter
                    height: 14
                    color: Qt.alpha(Skin.accent, 0.16)
                    border.width: 1
                    border.color: Qt.alpha(Skin.text, 0.16)
                }

                // Calibrated progress scale ticks (100 · 50 · 0)
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: 5
                    spacing: 5
                    Repeater {
                        model: 9
                        Rectangle {
                            required property int index
                            width: 1
                            height: index === 0 || index === 4 || index === 8 ? 6 : 3
                            color: index === 4 ? Skin.accent : Qt.alpha(Skin.text, 0.42)
                        }
                    }
                }

                // Metallic corner tape guide rollers
                Rectangle {
                    x: 8; y: parent.height - 9
                    width: 5; height: 5; radius: 2.5
                    color: Qt.alpha(Skin.text, 0.45)
                }
                Rectangle {
                    x: parent.width - 13; y: parent.height - 9
                    width: 5; height: 5; radius: 2.5
                    color: Qt.alpha(Skin.text, 0.45)
                }

                TapeReel {
                    id: leftReel
                    anchors.verticalCenter: parent.verticalCenter
                    x: 9
                    packRatio: 1.0 - root.clampedProgress * 0.74
                    spinDuration: 2700 + Math.round((1.0 - root.clampedProgress) * 950)
                }

                TapeReel {
                    id: rightReel
                    anchors.verticalCenter: parent.verticalCenter
                    x: parent.width - width - 9
                    packRatio: 0.26 + root.clampedProgress * 0.74
                    spinDuration: 2700 + Math.round(root.clampedProgress * 950)
                }

                // Subtle specular glass glint across upper tape window
                Rectangle {
                    visible: !Skin.ansi
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    height: parent.height * 0.34
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.alpha(Skin.text, 0.12) }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                }
            }
        }

        // Chamfered trapezoidal bottom tape-head bridge flush with cassette bottom lip
        Item {
            id: bridgeWrap
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 0
            width: Math.round(parent.width * 0.68)
            height: 30

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: Skin.recordGroove
                    strokeColor: Skin.ansi ? Skin.outline : Qt.alpha(Skin.text, 0.30)
                    strokeWidth: 1.2
                    startX: 10; startY: 2
                    PathLine { x: bridgeWrap.width - 10; y: 2 }
                    PathLine { x: bridgeWrap.width - 1; y: bridgeWrap.height - 1 }
                    PathLine { x: 1; y: bridgeWrap.height - 1 }
                    PathLine { x: 10; y: 2 }
                }
            }

            Row {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 2
                spacing: 12

                Rectangle {
                    width: 9; height: 9; radius: Skin.ansi ? 0 : 4.5
                    color: Skin.record; border.width: 1; border.color: Qt.alpha(Skin.text, 0.38)
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 6; height: 6; radius: Skin.ansi ? 0 : 1
                    color: Skin.record; border.width: 1; border.color: Qt.alpha(Skin.text, 0.26)
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 28; height: 9; radius: Skin.ansi ? 0 : 2
                    color: Qt.alpha(Skin.accent, 0.38 + 0.45 * root.bass)
                    border.width: 1; border.color: Qt.alpha(Skin.accent, 0.78)
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 6; height: 6; radius: Skin.ansi ? 0 : 1
                    color: Skin.record; border.width: 1; border.color: Qt.alpha(Skin.text, 0.26)
                }
                Rectangle {
                    width: 9; height: 9; radius: Skin.ansi ? 0 : 4.5
                    color: Skin.record; border.width: 1; border.color: Qt.alpha(Skin.text, 0.38)
                }
            }
        }
    }

    // Live 24-bar cava spectrum readout below the cassette with bright peak caps
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: shell.bottom
        anchors.topMargin: 10
        spacing: 3
        height: 22

        Repeater {
            model: root.specBars
            Item {
                id: barWrap
                required property int index
                readonly property real lvl: root.levels[barWrap.index] || 0
                width: 5
                height: 22

                Rectangle {
                    id: colFill
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 3 + 17 * barWrap.lvl
                    radius: Skin.ansi ? 0 : width / 2
                    color: Skin.accent
                    opacity: 0.35 + 0.65 * barWrap.lvl
                    Behavior on height { NumberAnimation { duration: 90 } }
                }

                // Bright peak indicator cap (highlights in accent on strong peaks)
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: Math.max(0, barWrap.height - colFill.height - 3)
                    width: parent.width
                    height: 2
                    radius: Skin.ansi ? 0 : 1
                    color: barWrap.lvl > 0.65 ? Skin.accent : Skin.text
                    opacity: barWrap.lvl > 0.08 ? 0.85 : 0.15
                }
            }
        }
    }
}
