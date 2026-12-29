pragma ComponentBehavior: Bound

// Detailed turntable vinyl record: glossy dark grooved outer band with track-gap rings,
// circular album-art center label (33⅓ RPM · STEREO) with metallic spindle, stationary
// light reflection across spinning grooves, and a multi-part articulated tonearm with
// counterweight, angled headshell, finger-lift tab, and stylus cue LED.

import QtQuick
import QtQuick.Effects
import qs.modules.common
import qs.modules.common.widgets

Item {
    id: root

    property string artUrl: ""
    property bool spinning: false
    property real progress: 0
    property real bass: 0
    property real discSize: 192

    readonly property real clampedProgress: Math.max(0, Math.min(1, root.progress))

    // Spinning vinyl platter + grooves + printed artwork label
    Item {
        id: platter
        anchors.centerIn: parent
        width: root.discSize
        height: root.discSize

        RotationAnimator on rotation {
            from: platter.rotation
            to: platter.rotation + 360
            duration: 9000 // literal: 33 RPM turntable visual cadence
            loops: Animation.Infinite
            running: root.spinning && root.visible
        }

        // Deep pressed vinyl disc base + subtle Technics-style outer strobe dots
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: Skin.recordGroove
            border.width: 2
            border.color: Skin.ansi ? Skin.accent : Qt.alpha(Skin.text, 0.28)
        }
        Repeater {
            model: Skin.ansi ? 0 : 36
            Item {
                required property int index
                anchors.fill: parent
                rotation: index * 10
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 2
                    width: 2
                    height: 1.5
                    radius: 0.75
                    color: Qt.alpha(Skin.text, index % 3 === 0 ? 0.36 : 0.18)
                }
            }
        }

        // Subtle picture-disc artwork bleed softly under the outer vinyl grooves
        Item {
            anchors.centerIn: parent
            width: parent.width - 6
            height: width
            opacity: Skin.ansi ? 0.35 : 0.42

            Image {
                id: outerArt
                anchors.fill: parent
                source: root.artUrl
                visible: false
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                sourceSize: Qt.size(width * 2, height * 2)
            }
            Rectangle {
                id: outerMask
                anchors.fill: parent
                radius: width / 2
                visible: false
                layer.enabled: true
            }
            MultiEffect {
                anchors.fill: parent
                visible: outerArt.status === Image.Ready
                source: outerArt
                maskEnabled: true
                maskSource: outerMask
            }
        }

        // Outer lead-in rim + dense concentric micro-grooves + track separator bands
        Repeater {
            model: 12
            Rectangle {
                required property int index
                readonly property bool isTrackGap: index === 3 || index === 7 || index === 10
                anchors.centerIn: parent
                width: platter.width * (0.96 - index * 0.032)
                height: width
                radius: width / 2
                color: "transparent"
                border.width: isTrackGap ? 1.8 : 1
                border.color: isTrackGap ? Skin.recordGroove
                    : (index % 2 === 0 ? Qt.alpha(Skin.text, 0.26) : Qt.alpha(Skin.recordGroove, 0.72))
                opacity: (isTrackGap ? 0.85 : 0.55) + 0.1 * root.bass
            }
        }

        // Glossy deadwax run-out ring framing the center artwork label
        Rectangle {
            anchors.centerIn: parent
            width: platter.width * 0.62
            height: width
            radius: width / 2
            color: Qt.alpha(Skin.recordGroove, 0.86)
            border.width: 1.5
            border.color: Qt.alpha(Skin.accent, 0.48 + 0.32 * root.bass)
        }

        // High-res circular album-art center record label (57% of disc diameter)
        Item {
            id: centerLabel
            anchors.centerIn: parent
            width: platter.width * 0.57
            height: width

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
            Rectangle {
                id: labelMask
                anchors.fill: parent
                radius: width / 2
                visible: false
                layer.enabled: true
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
                radius: width / 2
                color: Skin.record
                MaterialSymbol {
                    anchors.centerIn: parent
                    text: "music_note"
                    iconSize: parent.width * 0.36
                    color: Skin.subtext
                }
            }

            // Printed record-label accent hairline & micro typography collar
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: "transparent"
                border.width: 2
                border.color: Qt.alpha(Skin.accent, 0.72)
            }
            Rectangle {
                anchors.centerIn: parent
                width: parent.width * 0.88
                height: width
                radius: width / 2
                color: "transparent"
                border.width: 1
                border.color: Qt.alpha(Skin.text, 0.25)
            }

            // Center spindle boss with 33⅓ micro-plate
            Rectangle {
                anchors.centerIn: parent
                width: Math.max(24, Math.round(parent.width * 0.30))
                height: width
                radius: width / 2
                color: Qt.alpha(Skin.recordGroove, 0.90)
                border.width: 1.5
                border.color: Qt.alpha(Skin.accent, 0.75 + 0.25 * root.bass)
                scale: 1 + 0.04 * root.bass

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: 2
                    text: "33⅓"
                    textFormat: Text.PlainText
                    color: Qt.alpha(Skin.text, 0.80)
                    font.family: Skin.fontNumbers
                    font.pixelSize: Math.max(6, Math.round(Appearance.font.pixelSize.smallest * 0.62))
                    font.weight: Font.Bold
                    renderType: Text.NativeRendering
                }

                // Brushed metallic spindle hole
                Rectangle {
                    anchors.centerIn: parent
                    width: Math.max(8, Math.round(parent.width * 0.32))
                    height: width
                    radius: width / 2
                    color: Skin.plate
                    border.width: 1.5
                    border.color: Qt.alpha(Skin.text, 0.65)
                    Rectangle {
                        anchors.centerIn: parent
                        width: 3
                        height: 3
                        radius: 1.5
                        color: Skin.recordGroove
                    }
                }
            }
        }
    }

    // Stationary anisotropic specular light sweep across the spinning vinyl grooves (painted once)
    Canvas {
        id: vinylSheen
        anchors.centerIn: parent
        width: root.discSize
        height: root.discSize
        visible: !Skin.ansi
        opacity: 0.32 + 0.08 * root.bass

        onWidthChanged: if (visible) requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        Connections {
            target: Skin
            function onTextChanged(): void { if (vinylSheen.visible) vinylSheen.requestPaint() }
            function onAccentChanged(): void { if (vinylSheen.visible) vinylSheen.requestPaint() }
        }

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            ctx.clearRect(0, 0, width, height)
            const cx = width / 2
            const cy = height / 2
            const r = width / 2 - 1

            ctx.save()
            ctx.beginPath()
            ctx.arc(cx, cy, r, 0, Math.PI * 2)
            ctx.clip()

            const sweeps = [
                { a0: -0.92, a1: -0.58, c: String(Qt.alpha(Skin.text, 0.16)) },
                { a0: -0.78, a1: -0.66, c: String(Qt.alpha(Skin.text, 0.38)) },
                { a0: 2.22, a1: 2.56, c: String(Qt.alpha(Skin.text, 0.14)) },
                { a0: 2.36, a1: 2.48, c: String(Qt.alpha(Skin.text, 0.32)) }
            ]
            for (let i = 0; i < sweeps.length; i++) {
                const s = sweeps[i]
                ctx.beginPath()
                ctx.moveTo(cx, cy)
                ctx.arc(cx, cy, r, s.a0, s.a1)
                ctx.closePath()
                ctx.fillStyle = s.c
                ctx.fill()
            }
            ctx.restore()
        }
    }

    // Articulated S-shaped metallic turntable tonearm:
    // Exact geometry so stylus lands cleanly on outer vinyl groove (r≈83) at 0% and tracks
    // smoothly to inner run-out groove (r≈57) at 100%, never crossing onto the center label,
    // and rests off the disc on its cradle clip when paused.
    Item {
        id: tonearm
        anchors.fill: parent

        readonly property real pivotX: width - 16
        readonly property real pivotY: 22
        readonly property real armLen: Math.round(root.discSize * 0.48)
        readonly property real targetAngle: root.spinning ? (4 + root.clampedProgress * 13) : -8

        // Arm-rest cradle clip at right margin
        Rectangle {
            x: tonearm.pivotX + 2
            y: Math.round(tonearm.pivotY + tonearm.armLen + 6)
            width: 7
            height: 10
            radius: Skin.ansi ? 0 : 2
            color: Skin.record
            border.width: 1
            border.color: Qt.alpha(Skin.text, 0.42)
        }

        // Machined gimbal pivot pedestal
        Rectangle {
            x: tonearm.pivotX - 13
            y: tonearm.pivotY - 13
            width: 26
            height: 26
            radius: Skin.ansi ? 0 : 13
            color: Skin.record
            border.width: 1.5
            border.color: Skin.ansi ? Skin.accent : Qt.alpha(Skin.text, 0.45)

            Rectangle {
                anchors.centerIn: parent
                width: 16
                height: 16
                radius: Skin.ansi ? 0 : 8
                color: Skin.recordGroove
                border.width: 1
                border.color: Qt.alpha(Skin.text, 0.32)

                Rectangle {
                    anchors.centerIn: parent
                    width: 6
                    height: 6
                    radius: Skin.ansi ? 0 : 3
                    color: Skin.accent
                }
            }
        }

        // Pivoting arm assembly
        Item {
            x: tonearm.pivotX
            y: tonearm.pivotY
            width: 1
            height: 1
            rotation: tonearm.targetAngle
            Behavior on rotation {
                enabled: Appearance.animationsEnabled
                NumberAnimation { duration: 520; easing.type: Easing.OutCubic }
            }

            // Knurled rear counterweight barrel
            Rectangle {
                x: -4
                y: -18
                width: 8
                height: 12
                radius: Skin.ansi ? 0 : 2
                color: Skin.subtext
                border.width: 1
                border.color: Qt.alpha(Skin.recordGroove, 0.8)
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    y: 4
                    height: 1
                    color: Qt.alpha(Skin.accent, 0.8)
                }
            }

            // Soft shadow under arm tube
            Rectangle {
                visible: !Skin.ansi
                x: 1
                y: 2
                width: 3.5
                height: tonearm.armLen
                radius: 2
                color: Qt.alpha(Skin.recordGroove, 0.5)
            }

            // Brushed metallic tonearm tube
            Rectangle {
                x: -1.75
                y: 0
                width: 3.5
                height: tonearm.armLen
                radius: Skin.ansi ? 0 : 1.75
                color: Skin.text
                opacity: 0.90
            }

            // Angled lower neck + headshell cartridge + finger-lift tab + cue LED
            Rectangle {
                x: -1.75
                y: tonearm.armLen - 2
                width: 3.5
                height: 22
                radius: Skin.ansi ? 0 : 1.75
                color: Skin.text
                opacity: 0.90
                transformOrigin: Item.Top
                rotation: 22

                // Finger-lift spur
                Rectangle {
                    x: 4
                    y: parent.height - 1
                    width: 8
                    height: 2
                    radius: Skin.ansi ? 0 : 1
                    color: Skin.text
                    opacity: 0.85
                }

                // Headshell cartridge housing
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height - 4
                    width: 11
                    height: 18
                    radius: Skin.ansi ? 0 : 2
                    color: Skin.recordGroove
                    border.width: 1.5
                    border.color: Skin.accent

                    // Metallic cartridge trim stripe
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 4
                        width: 7
                        height: 2
                        color: Qt.alpha(Skin.text, 0.55)
                    }

                    // Stylus cue indicator LED (glows in accent while spinning)
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 2.5
                        width: 4
                        height: 4
                        radius: Skin.ansi ? 0 : 2
                        color: root.spinning ? Skin.accent : Skin.subtext
                    }
                }
            }
        }
    }
}
