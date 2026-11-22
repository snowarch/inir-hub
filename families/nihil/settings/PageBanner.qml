pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs.modules.nihil.style

// The head of a page: its glyph on the accent, its name and what it holds, over NiHiL's own pattern. Each page draws its
// own turn of the pattern, so a page is known by its look; the pattern flows from one turn to the next.
ClippingRectangle {
    id: root

    property string glyph: "tune"
    property string title: ""
    property string summary: ""
    property real seed: 0.37
    // Room kept free on the right, where Settings' window buttons sit.
    property real reserve: 0

    radius: NihilStyle.r(26)
    color: NihilStyle.inset

    NPattern {
        anchors.fill: parent
        seed: root.seed
        glow: 0.85
        Behavior on seed { NumberAnimation { duration: NihilStyle.durationMedium; easing.type: Easing.OutCubic } }
    }
    // The glyph again, large and faint, leaving the banner on the right.
    NIcon {
        anchors.right: parent.right
        anchors.rightMargin: -NihilStyle.s(20)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: -NihilStyle.s(34)
        text: root.glyph
        size: NihilStyle.s(156)
        color: Qt.alpha(NihilStyle.text, 0.07)
    }

    Rectangle {
        id: disc
        x: NihilStyle.s(26)
        anchors.verticalCenter: parent.verticalCenter
        width: NihilStyle.s(56)
        height: width
        radius: width / 2
        color: NihilStyle.accent

        NIcon {
            anchors.centerIn: parent
            text: root.glyph
            size: NihilStyle.s(26)
            color: NihilStyle.accentText
        }
    }

    Column {
        anchors.left: disc.right
        anchors.leftMargin: NihilStyle.s(20)
        anchors.right: parent.right
        anchors.rightMargin: root.reserve + NihilStyle.s(20)
        anchors.verticalCenter: parent.verticalCenter
        spacing: NihilStyle.s(4)

        NDisplay {
            width: parent.width
            text: root.title
            size: NihilStyle.s(30)
            font.weight: Font.DemiBold
            font.letterSpacing: -NihilStyle.s(30) * 0.02
        }
        NText {
            width: parent.width
            text: root.summary
            elide: Text.ElideRight
            font.pixelSize: NihilStyle.textBody
            color: NihilStyle.textSecondary
        }
    }
}
