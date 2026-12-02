import QtQuick
import qs.modules.nihil.style

// NiHiL's part `familyTransition`: what the family switch overlay (FamilyTransitionOverlay.qml) shows on the way in.
// A single pane of glass rises over the veiled wallpaper, its mark in the middle, and one light crosses its lower edge
// as the sheet lands. It leaves the way it came: the light first, then the pane.
Item {
    id: nihilRoot
    required property var overlay
    // The glass sits over a blur the overlay already drew; the pane itself is not blurred again.
    readonly property real blur: 0.9
    readonly property real tint: 0.12
    readonly property color plate: NihilStyle.background
    anchors.fill: parent

    property bool entered: false
    Component.onCompleted: Qt.callLater(() => entered = true)
    readonly property bool shown: !overlay._phase && entered

    NGlass {
        id: pane
        anchors.centerIn: parent
        width: NihilStyle.s(260)
        height: NihilStyle.s(184)
        radius: NihilStyle.radiusPanel
        blurred: false
        opacity: nihilRoot.shown ? 1 : 0
        scale: nihilRoot.shown ? 1 : (overlay._phase ? 0.96 : 0.92)

        Behavior on opacity {
            NumberAnimation {
                duration: overlay._phase ? NihilStyle.durationRecede : NihilStyle.durationEmerge
                easing.type: Easing.BezierSpline
                easing.bezierCurve: NihilStyle.curveFold
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: overlay._phase ? NihilStyle.durationRecede : NihilStyle.durationEmerge
                easing.type: Easing.BezierSpline
                easing.bezierCurve: NihilStyle.curveFold
            }
        }

        NLogo {
            id: mark
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: NihilStyle.s(38)
            size: NihilStyle.s(52)
        }

        NText {
            id: title
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: mark.bottom
            anchors.topMargin: NihilStyle.s(16)
            text: "NiHiL"
            font.family: NihilStyle.titleFontFamily
            font.pixelSize: NihilStyle.textTitle
            font.weight: Font.Medium
            color: NihilStyle.text
        }

        NText {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: title.bottom
            anchors.topMargin: NihilStyle.s(4)
            text: "One sheet of glass"
            font.pixelSize: NihilStyle.textSmall
            color: NihilStyle.textSecondary
        }

        // One light along the lower edge: the sheet's own light, grown from its centre.
        Rectangle {
            id: light
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: NihilStyle.s(1)
            width: nihilRoot.shown ? pane.width * 0.56 : 0
            height: NihilStyle.s(2)
            radius: height / 2
            color: NihilStyle.highlight

            Behavior on width {
                NumberAnimation {
                    duration: overlay._phase ? NihilStyle.durationRecede : NihilStyle.durationLong
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: NihilStyle.curveFold
                }
            }
        }
    }
}
