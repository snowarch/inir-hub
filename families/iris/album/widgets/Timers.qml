import QtQuick
import qs.services
import qs.modules.common.widgets
import qs.modules.iris.widgets

// Focus, stopwatch and timer as rings: each closes as its time goes, and the ring is the key that starts and holds it. Small
// shows the one that matters. A right click starts it over; the wheel sets its length while it waits.
Print {
    id: sheet
    body: Item {
        id: page
        readonly property var face: sheet.face
        component Timepiece: Ring {
            id: piece
            required property var timer
            property real figure: 22
            readonly property bool live: page.face.live(piece.timer)
            value: piece.live || piece.timer.paused ? piece.timer.progress : 0
            tint: piece.timer.key === "focus" ? sheet.spark : piece.timer.key === "countdown" ? sheet.spark2 : sheet.ink
            stroke: Math.max(4, Math.round(piece.width * 0.075))
            Accessible.role: Accessible.Button
            Accessible.name: piece.timer.label + ", " + piece.timer.value
            Accessible.onPressAction: page.face.toggle(piece.timer.key)
            Rectangle { anchors.fill: parent; anchors.margins: piece.stroke * 1.6; radius: width / 2; color: hover.hovered ? sheet.key : "transparent" }
            FaceText { id: figure; face: page.face; anchors.horizontalCenter: parent.horizontalCenter; y: Math.round(parent.height * 0.5 - height * 0.62); text: piece.timer.value; size: piece.figure; weight: Font.Bold; font.features: ({ "tnum": 1 }); color: sheet.ink }
            MaterialSymbol { anchors.horizontalCenter: parent.horizontalCenter; y: figure.y + figure.height - 2; text: piece.live ? "pause" : "play_arrow"; fill: 1; iconSize: page.face.px(piece.figure * 0.85); color: piece.live ? piece.tint : sheet.ink2 }
            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            TapHandler { acceptedButtons: Qt.LeftButton | Qt.RightButton; onTapped: (point, button) => button === Qt.RightButton ? page.face.reset(piece.timer.key) : page.face.toggle(piece.timer.key) }
            WheelHandler {
                enabled: piece.timer.key !== "stopwatch" && !piece.timer.running
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: event => piece.timer.key === "focus" ? TimerService.adjustPomodoroLap(event.angleDelta.y > 0 ? 60 : -60) : TimerService.adjustCountdownDuration(event.angleDelta.y > 0 ? 60 : -60)
            }
        }
        Loader {
            active: page.face.small
            anchors.fill: parent
            sourceComponent: Item {
                Timepiece { timer: page.face.lead; figure: 21; height: parent.height - name.height - page.face.dp(8); width: height; anchors.horizontalCenter: parent.horizontalCenter }
                FaceText { id: name; face: page.face; y: parent.height - height; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: page.face.lead.label; size: 14; weight: Font.DemiBold; color: sheet.ink }
            }
        }
        Loader {
            active: page.face.medium
            anchors.fill: parent
            sourceComponent: Row {
                id: three
                spacing: page.face.dp(16)
                Repeater {
                    model: page.face.timers
                    Item {
                        id: one
                        required property var modelData
                        width: Math.floor((page.width - 2 * three.spacing) / 3)
                        height: page.height
                        Timepiece { timer: one.modelData; figure: 18; width: Math.min(parent.width, parent.height - under.height - page.face.dp(8)); height: width; anchors.horizontalCenter: parent.horizontalCenter }
                        FaceText { id: under; face: page.face; y: parent.height - height; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: one.modelData.label; size: 13; weight: Font.DemiBold; color: sheet.ink2 }
                    }
                }
            }
        }
        Loader {
            active: page.face.large
            anchors.fill: parent
            sourceComponent: Item {
                readonly property var others: page.face.timers.filter(timer => timer.key !== page.face.lead.key)
                Timepiece { id: big; timer: page.face.lead; figure: 36; width: page.face.dp(190); height: width; anchors.horizontalCenter: parent.horizontalCenter }
                FaceText { face: page.face; y: big.height + page.face.dp(6); width: parent.width; horizontalAlignment: Text.AlignHCenter; text: page.face.lead.label; size: 14.5; weight: Font.DemiBold; color: sheet.ink }
                Row {
                    y: parent.height - height
                    width: parent.width
                    Repeater {
                        model: parent.parent.others
                        Item {
                            id: other
                            required property var modelData
                            width: Math.floor(parent.width / 2)
                            height: page.face.dp(82)
                            Timepiece { id: ring; timer: other.modelData; figure: 16; width: page.face.dp(82); height: width }
                            FaceText { face: page.face; x: ring.width + page.face.dp(10); width: parent.width - x; anchors.verticalCenter: parent.verticalCenter; text: other.modelData.label; size: 13; weight: Font.DemiBold; color: sheet.ink2 }
                        }
                    }
                }
            }
        }
    }
}
