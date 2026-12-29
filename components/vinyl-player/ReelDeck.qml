pragma ComponentBehavior: Bound

// Studio Open-Reel Master Tape Deck (inspired by Revox B77 / Technics RS-1500):
// brushed anodized studio faceplate with 4 corner rack bolts, two large exposed 3-spoke
// machined aluminum NAB tape reels with wound magnetic tape packs shifting with track progress,
// routed tape ribbon across aluminum tension rollers & 3-head magnetic headblock (ERASE·REC·PLAY),
// central album-art master tape label, and twin backlit analog VU meters with ballistic needles
// driven live by cava stereo-split energy (low-mid Left, mid-high Right).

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

    readonly property var bands: Spectrum.levels(root.points, 8, root.ceiling)
    readonly property real clampedProgress: Math.max(0, Math.min(1, root.progress))
    readonly property real chassisRadius: Skin.ansi ? 0 : 10

    // Authentic analog VU meter ballistics (fast attack, smooth mechanical needle decay)
    property real vuLeft: 0
    property real vuRight: 0
    FrameAnimation {
        running: root.visible && root.spinning
        onRunningChanged: if (!running) { root.vuLeft = 0; root.vuRight = 0 }
        onTriggered: {
            const b = root.bands
            const rawL = Math.sqrt(Math.min(1, ((b[0] || 0) + (b[1] || 0) + (b[2] || 0) + (b[3] || 0)) / 3.2))
            const rawR = Math.sqrt(Math.min(1, ((b[2] || 0) + (b[4] || 0) + (b[5] || 0) + (b[6] || 0)) / 3.2))
            root.vuLeft += (rawL - root.vuLeft) * Math.min(1, frameTime * (rawL > root.vuLeft ? 18 : 6))
            root.vuRight += (rawR - root.vuRight) * Math.min(1, frameTime * (rawR > root.vuRight ? 18 : 6))
        }
    }

    // Soft bass-reactive studio aura behind deck (disabled in ANSi)
    Rectangle {
        anchors.centerIn: deck
        width: deck.width
        height: deck.height
        radius: root.chassisRadius
        color: Skin.ansi ? "transparent" : Skin.accent
        visible: !Skin.ansi
        layer.enabled: root.visible && !Skin.ansi
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Skin.accent
            shadowBlur: 1
            blurMax: 36
            shadowScale: 1.03 + 0.08 * root.bass
            shadowOpacity: 0.20 + 0.58 * root.bass
        }
    }

    // Studio Reel-to-Reel Deck Chassis (216 x 204)
    Rectangle {
        id: deck
        anchors.centerIn: parent
        width: Math.min(parent.width - 4, 216)
        height: Math.min(parent.height - 6, 204)
        radius: root.chassisRadius
        color: Skin.record
        border.width: Skin.ansi ? Skin.ansiStroke : 1.5
        border.color: Skin.ansi ? Skin.accent : Qt.alpha(Skin.text, 0.30)

        // Brushed aluminum top-half sheen
        Rectangle {
            visible: !Skin.ansi
            anchors.fill: parent
            anchors.margins: 1.5
            radius: Math.max(0, root.chassisRadius - 1)
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.alpha(Skin.text, 0.10) }
                GradientStop { position: 0.52; color: "transparent" }
                GradientStop { position: 0.53; color: Qt.alpha(Skin.recordGroove, 0.25) }
                GradientStop { position: 1.0; color: Qt.alpha(Skin.recordGroove, 0.42) }
            }
        }

        // Studio faceplate horizontal divider between reel deck and meter console
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            y: 112
            height: 1
            color: Skin.ansi ? Skin.outline : Qt.alpha(Skin.text, 0.20)
        }

        // 4 corner rack-mount hex bolts
        Repeater {
            model: [
                { cx: 9, cy: 9 },
                { cx: deck.width - 9, cy: 9 },
                { cx: 9, cy: deck.height - 9 },
                { cx: deck.width - 9, cy: deck.height - 9 }
            ]
            Rectangle {
                required property var modelData
                x: modelData.cx - 3
                y: modelData.cy - 3
                width: 6
                height: 6
                radius: Skin.ansi ? 0 : 3
                color: Skin.recordGroove
                border.width: 1
                border.color: Qt.alpha(Skin.text, 0.35)
            }
        }

        // Top studio plate label: MASTER · 15 IPS · 2-TRACK
        RowLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            anchors.topMargin: 4
            spacing: 6

            Text {
                text: "MASTER"
                textFormat: Text.PlainText
                color: Skin.accent
                font.family: Skin.fontNumbers
                font.pixelSize: Math.max(7, Math.round(Appearance.font.pixelSize.smallest * 0.72))
                font.weight: Font.Bold
                renderType: Text.NativeRendering
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Qt.alpha(Skin.text, 0.16)
            }

            Text {
                text: "15 IPS · NAB"
                textFormat: Text.PlainText
                color: Skin.subtext
                font.family: Skin.fontNumbers
                font.pixelSize: Math.max(7, Math.round(Appearance.font.pixelSize.smallest * 0.70))
                font.weight: Font.DemiBold
                renderType: Text.NativeRendering
            }
        }

        // Continuous routed tape path (left reel -> left roller -> headblock -> right roller -> right reel)
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: "transparent"
                strokeColor: Qt.alpha(Skin.accent, 0.52)
                strokeWidth: 1.5
                startX: 26; startY: 78
                PathLine { x: 34; y: 124 }
                PathLine { x: deck.width / 2; y: 132 }
                PathLine { x: deck.width - 34; y: 124 }
                PathLine { x: deck.width - 26; y: 78 }
            }
        }

        // Reusable 3-spoke machined aluminum NAB studio tape reel
        component NabReel: Item {
            id: reel
            property real packRatio: 0.5
            property int spinDuration: 4200
            width: 88
            height: 88

            // Recessed dark platter bay behind the open reel
            Rectangle {
                anchors.centerIn: parent
                width: parent.width + 2
                height: width
                radius: width / 2
                color: Qt.alpha(Skin.recordGroove, 0.75)
            }

            // Wound dark magnetic tape pack (visible behind the 3 aluminum flange cutouts)
            Rectangle {
                anchors.centerIn: parent
                width: 34 + 46 * reel.packRatio
                height: width
                radius: width / 2
                color: Qt.alpha(Skin.accent, 0.34)
                border.width: 1.5
                border.color: Qt.alpha(Skin.accent, 0.72)

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width * 0.78
                    height: width
                    radius: width / 2
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.alpha(Skin.recordGroove, 0.45)
                }
            }

            // Spinning machined 3-spoke aluminum reel flange
            Item {
                id: flange
                anchors.fill: parent

                RotationAnimator on rotation {
                    from: flange.rotation
                    to: flange.rotation - 360
                    duration: reel.spinDuration
                    loops: Animation.Infinite
                    running: root.spinning && root.visible
                }

                // Outer aluminum rim
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"
                    border.width: 5
                    border.color: Skin.ansi ? Skin.text : Qt.alpha(Skin.text, 0.62)
                }
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.alpha(Skin.recordGroove, 0.55)
                }

                // 3 radial aluminum spokes
                Repeater {
                    model: 3
                    Item {
                        required property int index
                        anchors.fill: parent
                        rotation: index * 120

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 4
                            width: 10
                            height: flange.height / 2 - 14
                            radius: Skin.ansi ? 0 : 2
                            color: Skin.ansi ? Skin.plate : Qt.alpha(Skin.text, 0.56)
                            border.width: 1
                            border.color: Qt.alpha(Skin.recordGroove, 0.45)
                        }
                    }
                }

                // Center NAB 3-prong locking hub adapter
                Rectangle {
                    anchors.centerIn: parent
                    width: 28
                    height: 28
                    radius: width / 2
                    color: Skin.recordGroove
                    border.width: 2
                    border.color: Skin.accent

                    Repeater {
                        model: 3
                        Item {
                            required property int index
                            anchors.fill: parent
                            rotation: index * 120 + 60
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 3
                                width: 2.5
                                height: 5
                                color: Skin.text
                            }
                        }
                    }

                    Rectangle {
                        anchors.centerIn: parent
                        width: 9
                        height: 9
                        radius: width / 2
                        color: Skin.plate
                        border.width: 1
                        border.color: Skin.text
                    }
                }
            }
        }

        // Left supply reel (empties as track progresses)
        NabReel {
            x: 13
            y: 18
            packRatio: 1.0 - root.clampedProgress * 0.72
            spinDuration: 3600 + Math.round((1.0 - root.clampedProgress) * 1400)
        }

        // Right take-up reel (fills as track progresses)
        NabReel {
            x: deck.width - width - 13
            y: 18
            packRatio: 0.28 + root.clampedProgress * 0.72
            spinDuration: 3600 + Math.round(root.clampedProgress * 1400)
        }

        // Left & right machined aluminum tension rollers
        Rectangle {
            x: 27; y: 117
            width: 14; height: 14; radius: Skin.ansi ? 0 : 7
            color: Skin.plate
            border.width: 1.5; border.color: Qt.alpha(Skin.text, 0.55)
            Rectangle { anchors.centerIn: parent; width: 4; height: 4; radius: 2; color: Skin.recordGroove }
        }
        Rectangle {
            x: deck.width - 41; y: 117
            width: 14; height: 14; radius: Skin.ansi ? 0 : 7
            color: Skin.plate
            border.width: 1.5; border.color: Qt.alpha(Skin.text, 0.55)
            Rectangle { anchors.centerIn: parent; width: 4; height: 4; radius: 2; color: Skin.recordGroove }
        }

        // Central 3-head studio magnetic headblock shield (ERASE · REC · PLAY)
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 117
            width: 58
            height: 20
            radius: Skin.ansi ? 0 : 3
            color: Skin.recordGroove
            border.width: 1
            border.color: Skin.ansi ? Skin.accent : Qt.alpha(Skin.text, 0.38)

            Row {
                anchors.centerIn: parent
                spacing: 8

                Repeater {
                    model: 3
                    Rectangle {
                        required property int index
                        width: 7
                        height: 11
                        radius: Skin.ansi ? 0 : 1.5
                        color: index === 2 && root.spinning ? Skin.accent : Skin.plate
                        border.width: 1
                        border.color: Qt.alpha(Skin.text, 0.4)
                        Rectangle {
                            anchors.centerIn: parent
                            width: 1
                            height: 7
                            color: Skin.recordGroove
                        }
                    }
                }
            }
        }

        // Reusable Backlit Analog VU Meter with calibrated scale & ballistic needle
        component VuMeter: Rectangle {
            id: vu
            property string channel: "L"
            property real level: 0
            width: 64
            height: 46
            radius: Skin.ansi ? 0 : 4
            color: Skin.recordGroove
            border.width: 1
            border.color: Skin.ansi ? Skin.outline : Qt.alpha(Skin.text, 0.32)
            clip: true

            // Warm backlit meter wash
            Rectangle {
                visible: !Skin.ansi
                anchors.fill: parent
                anchors.margins: 1
                radius: 3
                color: Qt.alpha(Skin.accent, 0.12 + 0.08 * vu.level)
            }

            // Calibrated scale ticks (-20 .. 0 .. +3 dB)
            Repeater {
                model: 9
                Item {
                    required property int index
                    x: vu.width / 2
                    y: vu.height + 2
                    width: 1
                    height: 1
                    rotation: -42 + index * 10.5
                    Rectangle {
                        x: -0.5
                        y: -36
                        width: index >= 6 ? 1.5 : 1
                        height: index % 2 === 0 ? 5 : 3
                        color: index >= 7 ? Skin.accent : Qt.alpha(Skin.text, 0.62)
                    }
                }
            }

            // VU channel mark
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 6
                text: `VU·${vu.channel}`
                textFormat: Text.PlainText
                color: Skin.subtext
                font.family: Skin.fontNumbers
                font.pixelSize: Math.max(7, Math.round(Appearance.font.pixelSize.smallest * 0.68))
                font.weight: Font.Bold
                renderType: Text.NativeRendering
            }

            // Pivoting analog needle driven smoothly by FrameAnimation ballistics
            Item {
                x: vu.width / 2
                y: vu.height + 2
                width: 1
                height: 1
                rotation: -44 + vu.level * 86

                Rectangle {
                    x: -0.75
                    y: -38
                    width: 1.5
                    height: 36
                    color: vu.level > 0.78 ? Skin.accent : Skin.text
                }
            }

            // Bottom needle pivot cap
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: -4
                width: 12
                height: 12
                radius: 6
                color: Skin.plate
                border.width: 1
                border.color: Qt.alpha(Skin.text, 0.4)
            }
        }

        // Bottom Console Row: Left VU Meter · Center Album-Art Master Label · Right VU Meter
        RowLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            anchors.bottomMargin: 10
            spacing: 6

            VuMeter {
                channel: "L"
                level: root.vuLeft
            }

            // Square glossy album-art master reel label
            Item {
                Layout.fillWidth: true
                implicitHeight: 46

                Item {
                    anchors.centerIn: parent
                    width: 46
                    height: 46

                    Rectangle {
                        id: boxMask
                        anchors.fill: parent
                        radius: Skin.ansi ? 0 : 4
                        visible: false
                        layer.enabled: true
                    }

                    Image {
                        id: boxArt
                        anchors.fill: parent
                        source: root.artUrl
                        visible: false
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        sourceSize: Qt.size(96, 96)
                    }

                    MultiEffect {
                        anchors.fill: parent
                        visible: boxArt.status === Image.Ready
                        source: boxArt
                        maskEnabled: true
                        maskSource: boxMask
                    }

                    Rectangle {
                        anchors.fill: parent
                        visible: boxArt.status !== Image.Ready
                        radius: Skin.ansi ? 0 : 4
                        color: Skin.plate
                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: "music_note"
                            iconSize: 20
                            color: Skin.subtext
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: Skin.ansi ? 0 : 4
                        color: "transparent"
                        border.width: 1.5
                        border.color: root.spinning ? Skin.accent : Qt.alpha(Skin.text, 0.35)
                    }
                }
            }

            VuMeter {
                channel: "R"
                level: root.vuRight
            }
        }
    }
}
