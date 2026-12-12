pragma ComponentBehavior: Bound

// The wheel: a full-screen overlay with the formats around a body. Point at one and release Alt, click it, or press
// its number; Escape, a right click or a click outside closes it.
//
// It wears the global style Material uses (Appearance.globalStyle) through the shell's own parts: PanelSurface paints
// the body as each style paints its panels, RippleButton the formats as each style paints its buttons. On top of them:
//   material, aurora → a round disc (aurora: frosted glass)      cards → every format on a card of its own
//   cookie           → a cookie silhouette that turns to the pick angel → the offset glass shelf behind the body
//   zzz              → a chamfered plate with its technical frame  inir, regalia, editorial → their square panel

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

PanelWindow {
    id: wheel

    required property var formats
    readonly property string look: Appearance.globalStyle
    readonly property bool cards: wheel.look === "cards"
    readonly property bool cookie: wheel.look === "cookie"
    readonly property bool round: wheel.look === "material" || wheel.look === "aurora"
    readonly property real radius: 140 // literal: the body's size, the reach of a flick of the mouse
    readonly property real hole: 44 // literal: the centre where no format is picked
    readonly property real step: 2 * Math.PI / Math.max(1, wheel.formats.length)
    readonly property int hovered: pointer.hovered
        ? wheel.sectorAt(pointer.point.position.x - stage.width / 2, pointer.point.position.y - stage.height / 2) : -1

    signal chosen(string format)
    signal cancelled()

    function sectorAt(dx: real, dy: real): int {
        if (Math.hypot(dx, dy) < wheel.hole) return -1
        const angle = (Math.atan2(dx, -dy) + 2 * Math.PI) % (2 * Math.PI) // 0 at the top, clockwise
        return Math.floor((angle + wheel.step / 2) / wheel.step) % wheel.formats.length
    }

    function pick(): void {
        if (wheel.hovered >= 0) wheel.chosen(wheel.formats[wheel.hovered].id)
        else wheel.cancelled()
    }

    function labelFor(format: var, index: int): string {
        if (wheel.look === "inir") return "[" + (index + 1) + "] " + format.id
        if (wheel.look === "zzz") return format.label.toUpperCase()
        return format.label
    }

    WlrLayershell.namespace: "quickshell:image-wheel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    Item {
        id: stage
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: wheel.cancelled()
        Keys.onReleased: event => {
            if (event.key === Qt.Key_Alt && !event.isAutoRepeat) wheel.pick()
        }
        Keys.onPressed: event => {
            const n = event.key - Qt.Key_1
            if (n >= 0 && n < wheel.formats.length) {
                wheel.chosen(wheel.formats[n].id)
                event.accepted = true
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                wheel.pick()
                event.accepted = true
            }
        }

        // Passive: it follows the pointer over the format buttons too.
        HoverHandler { id: pointer }

        Rectangle {
            anchors.fill: parent
            color: Appearance.colors.colScrim
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) wheel.cancelled()
                else wheel.pick()
            }
        }

        Item {
            id: body
            anchors.centerIn: parent
            width: wheel.radius * 2
            height: width

            Loader {
                anchors.fill: parent
                active: Appearance.angelEverywhere
                sourceComponent: EscalonadoShadow { target: surface }
            }

            Loader {
                anchors.fill: parent
                active: wheel.cookie
                sourceComponent: MaterialCookie {
                    sides: 12
                    implicitSize: body.width
                    color: Appearance.colors.colLayer1Base
                    rotation: Math.max(0, wheel.hovered) * 360 / Math.max(1, wheel.formats.length) / 4
                    Behavior on rotation {
                        NumberAnimation {
                            duration: Appearance.animation.elementMove.duration
                            easing.type: Appearance.animation.elementMove.type
                            easing.bezierCurve: Appearance.animation.elementMove.bezierCurve
                        }
                    }
                }
            }

            PanelSurface {
                id: surface
                anchors.fill: parent
                visible: !wheel.cards && !wheel.cookie
                elevation: 2
                radiusOverride: wheel.round ? width / 2 : -1
                opaqueSurface: !Appearance.auroraEverywhere
                wallpaperBackdrop: Appearance.auroraEverywhere
                techFrame: Appearance.zzzEverywhere
                frameLabel: Translation.tr("Convert").toUpperCase()
                frameIndex: "IMG" // literal: a console marking beside the label, not prose
            }

            Repeater {
                model: wheel.formats
                delegate: Item {
                    id: slot
                    required property var modelData
                    required property int index
                    readonly property bool active: wheel.hovered === slot.index
                    readonly property real angle: slot.index * wheel.step
                    readonly property real reach: wheel.radius * (wheel.cards ? 0.78 : 0.62)
                    x: body.width / 2 + Math.sin(slot.angle) * slot.reach - width / 2
                    y: body.height / 2 - Math.cos(slot.angle) * slot.reach - height / 2
                    width: wheel.cards ? 112 : (wheel.look === "inir" ? 96 : 80) // literal: a target big enough to flick to
                    height: wheel.cards ? 64 : 44 // literal: a target big enough to flick to
                    scale: slot.active ? 1.08 : 1

                    Behavior on scale {
                        NumberAnimation {
                            duration: Appearance.animation.elementMoveFast.duration
                            easing.type: Appearance.animation.elementMoveFast.type
                        }
                    }

                    Loader {
                        anchors.fill: parent
                        active: wheel.cards
                        sourceComponent: PanelSurface { elevation: 2; cardStyle: true; opaqueSurface: true }
                    }

                    RippleButton {
                        id: button
                        anchors.fill: parent
                        anchors.margins: wheel.cards ? 8 : 0
                        toggled: slot.active
                        cookieMorphing: wheel.cookie
                        buttonText: wheel.labelFor(slot.modelData, slot.index)
                        onClicked: wheel.chosen(slot.modelData.id)
                        // RippleButton's own label keeps the layer ink when toggled; the pick sits on the toggled fill.
                        contentItem: StyledText {
                            text: button.buttonText
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            font.pixelSize: Appearance.font.pixelSize.large
                            font.weight: Font.DemiBold
                            color: Appearance.regaliaEverywhere
                                ? (button.toggled ? Appearance.regalia.primaryPlateInk : Appearance.regalia.onColor)
                                : Appearance.zzzEverywhere
                                    ? (button.toggled ? Appearance.zzz.inkOnSticker : Appearance.zzz.onColor)
                                    : (button.toggled ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer1)
                        }
                    }
                }
            }

            Loader {
                anchors.centerIn: parent
                width: wheel.hole * 2
                height: width
                active: wheel.cards
                sourceComponent: PanelSurface { elevation: 2; cardStyle: true; opaqueSurface: true }
            }

            Column {
                anchors.centerIn: parent
                spacing: 2
                MaterialSymbol {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "image"
                    iconSize: Appearance.font.pixelSize.huge
                    color: Appearance.colors.colOnLayer1
                }
                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: !wheel.cards && wheel.look !== "inir" // inir's wide [n] labels need the room
                    text: Translation.tr("Selected images")
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: Appearance.colors.colSubtext
                }
            }
        }

        PanelSurface {
            anchors.top: body.bottom
            anchors.topMargin: 24
            anchors.horizontalCenter: parent.horizontalCenter
            width: hint.implicitWidth + 32
            height: hint.implicitHeight + 16
            elevation: 2
            island: true
            opaqueSurface: true

            StyledText {
                id: hint
                anchors.centerIn: parent
                text: Translation.tr("Point at a format and release Alt, click it or press its number")
                font.pixelSize: Appearance.font.pixelSize.small
                color: Appearance.colors.colOnLayer1
            }
        }
    }
}
