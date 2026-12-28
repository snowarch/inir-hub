pragma ComponentBehavior: Bound

// Optical Compact Disc (CD) visualization: spinning full-bleed cover disc with silver
// bevel rim, genuine spectral rainbow diffraction wedges (using Qt.hsla — zero hardcoded hex),
// 44% mirror data-boundary ring with matrix pit ticks, raised translucent polycarbonate
// stacking collar, and hollow center spindle cutout.

import QtQuick
import QtQuick.Effects
import qs.modules.common
import qs.modules.common.widgets

Item {
    id: root

    property string artUrl: ""
    property bool spinning: false
    property real bass: 0
    property real discSize: 192

    // Spinning disc platter with cover artwork + optical CD center geometry
    Item {
        id: platter
        anchors.centerIn: parent
        width: root.discSize
        height: root.discSize

        RotationAnimator on rotation {
            from: platter.rotation
            to: platter.rotation + 360
            duration: 6000 // literal: optical CDs spin brisker than 33 RPM vinyl
            loops: Animation.Infinite
            running: root.spinning && root.visible
        }

        // Full-bleed cover artwork inside 2px silver rim
        Item {
            anchors.centerIn: parent
            width: parent.width - 4
            height: width

            Image {
                id: cover
                anchors.fill: parent
                source: root.artUrl
                visible: false
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                sourceSize: Qt.size(width * 2, height * 2)
            }
            Rectangle {
                id: discMask
                anchors.fill: parent
                radius: width / 2
                visible: false
                layer.enabled: true
            }
            MultiEffect {
                anchors.fill: parent
                visible: cover.status === Image.Ready
                source: cover
                maskEnabled: true
                maskSource: discMask
            }
            Rectangle {
                anchors.fill: parent
                visible: cover.status !== Image.Ready
                radius: width / 2
                color: Skin.record
                MaterialSymbol {
                    anchors.centerIn: parent
                    text: "trip_origin"
                    iconSize: parent.width * 0.28
                    color: Skin.subtext
                }
            }
        }

        // Crisp silver outer polycarbonate edge & fine optical track boundary
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "transparent"
            border.width: 2.5
            border.color: Skin.ansi ? Skin.accent : Qt.alpha(Skin.text, 0.45)
        }
        Rectangle {
            anchors.centerIn: parent
            width: parent.width * 0.94
            height: width
            radius: width / 2
            color: "transparent"
            border.width: 1
            border.color: Qt.alpha(Skin.text, 0.22)
        }

        // Mirror inner data-boundary ring (44% real CD proportion) with 30 optical matrix ticks
        Rectangle {
            anchors.centerIn: parent
            width: parent.width * 0.44
            height: width
            radius: width / 2
            color: Qt.alpha(Skin.text, 0.16)
            border.width: 1.5
            border.color: Qt.alpha(Skin.text, 0.48)

            Repeater {
                model: 30
                Item {
                    required property int index
                    anchors.fill: parent
                    rotation: index * 12
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 2.5
                        width: 1.5
                        height: index % 5 === 0 ? 5 : 2.5
                        color: index % 5 === 0 ? Skin.accent : Qt.alpha(Skin.text, 0.48)
                    }
                }
            }
        }

        // Clear polycarbonate clamping & stacking ridge (32% CD proportion)
        Rectangle {
            anchors.centerIn: parent
            width: parent.width * 0.32
            height: width
            radius: width / 2
            color: Qt.alpha(Skin.record, 0.68)
            border.width: 2
            border.color: Qt.alpha(Skin.accent, 0.60 + 0.35 * root.bass)

            // Double tactile stacking bump
            Rectangle {
                anchors.centerIn: parent
                width: parent.width * 0.80
                height: width
                radius: width / 2
                color: "transparent"
                border.width: 1
                border.color: Qt.alpha(Skin.text, 0.38)
            }
            Rectangle {
                anchors.centerIn: parent
                width: parent.width * 0.64
                height: width
                radius: width / 2
                color: "transparent"
                border.width: 1
                border.color: Qt.alpha(Skin.accent, 0.38)
            }
        }

        // Hollow center spindle hole (16% real CD proportion) with chamfered inner depth ring
        Rectangle {
            anchors.centerIn: parent
            width: parent.width * 0.16
            height: width
            radius: width / 2
            color: Skin.recordGroove
            border.width: 2
            border.color: Qt.alpha(Skin.text, 0.56)

            Rectangle {
                anchors.fill: parent
                anchors.margins: 2
                radius: width / 2
                color: "transparent"
                border.width: 1
                border.color: Qt.alpha(Skin.accent, 0.42)
            }
        }
    }

    // Stationary rainbow prismatic diffraction sheen (subtly tilts with bass like optical light!)
    Canvas {
        id: rainbowPrism
        anchors.centerIn: parent
        width: root.discSize
        height: root.discSize
        visible: !Skin.ansi
        opacity: 0.56 + 0.16 * root.bass
        rotation: root.bass * 14

        onWidthChanged: if (visible) requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        Connections {
            target: Skin
            function onTextChanged(): void { if (rainbowPrism.visible) rainbowPrism.requestPaint() }
        }

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            ctx.clearRect(0, 0, width, height)
            const cx = width / 2
            const cy = height / 2
            const outerR = width / 2 - 2
            const innerR = width * 0.21

            ctx.save()
            // Clip to the optical data annulus (excluding hollow center hub)
            ctx.beginPath()
            ctx.arc(cx, cy, outerR, 0, Math.PI * 2, false)
            ctx.arc(cx, cy, innerR, 0, Math.PI * 2, true)
            ctx.clip()

            // Opposing spectral rainbow diffraction fans (cyan -> blue -> violet -> rose -> gold -> mint)
            const hues = [0.52, 0.60, 0.72, 0.86, 0.10, 0.36]
            const offsets = [-1.02, 2.12]
            for (let side = 0; side < offsets.length; side++) {
                const start = offsets[side]
                for (let i = 0; i < hues.length; i++) {
                    const a0 = start + i * 0.14
                    const a1 = a0 + 0.22
                    const alpha = side === 0 ? 0.36 : 0.28
                    ctx.beginPath()
                    ctx.moveTo(cx, cy)
                    ctx.arc(cx, cy, outerR, a0, a1)
                    ctx.closePath()
                    ctx.fillStyle = String(Qt.hsla(hues[i], 0.78, 0.68, alpha))
                    ctx.fill()
                }
                // Crisp white specular flash inside each diffraction fan
                ctx.beginPath()
                ctx.moveTo(cx, cy)
                ctx.arc(cx, cy, outerR, start + 0.36, start + 0.52)
                ctx.closePath()
                ctx.fillStyle = String(Qt.alpha(Skin.text, side === 0 ? 0.34 : 0.24))
                ctx.fill()
            }
            ctx.restore()
        }
    }
}
