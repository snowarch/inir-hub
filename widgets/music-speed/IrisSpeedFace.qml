pragma ComponentBehavior: Bound

// The desktop card in iRiS (the widget design "iRiS"). The speed leads as the figure, what it does to the song beside
// it, the slider at the foot. Small drops the song.
import QtQuick
import qs.services
import qs.modules.iris.style
import qs.modules.iris.components
import qs.modules.iris.widgets

IrisWidgetFace {
    id: root

    readonly property color live: root.nothing ? root.signal : root.accent
    readonly property bool working: Speed.usable && Speed.problem.length === 0

    FaceHeader {
        id: head
        face: root
        width: parent.width
        glyph: "speed"
        text: Translation.tr("Speed")
        trailing: root.small || !root.working ? "" : Speed.app
        tint: root.live
    }
    FaceFigure {
        id: figure
        face: root
        visible: root.working
        y: Math.round((head.height + slider.y - height) / 2) - (root.small ? root.dp(8) : 0)
        text: Speed.percent(Speed.rate)
        size: root.small ? 36 : 52
        // Wide digits, drawn wide: this font has a width axis.
        font.family: "Google Sans Flex"
        font.weight: Font.Normal
        font.variableAxes: ({ "wdth": 110, "wght": 540 })
        renderType: Text.QtRendering
        tone: Speed.rate === 1 ? root.ink : root.live
    }
    Column {
        visible: root.working
        x: root.small ? 0 : figure.width + root.dp(14)
        y: root.small ? figure.y + figure.height - root.dp(2) : Math.round(figure.y + (figure.height - height) / 2)
        width: (root.small ? parent.width : back.x - root.dp(8)) - x
        spacing: root.dp(2)
        FaceText {
            face: root
            width: parent.width
            text: Speed.word(Speed.rate)
            size: root.small ? 12 : 15
            weight: Font.DemiBold
            color: root.small ? root.inkSecondary : root.ink
        }
        FaceText {
            face: root
            visible: !root.small
            width: parent.width
            text: Speed.line
            size: 13
            color: root.inkSecondary
        }
    }
    FaceAction {
        id: back
        face: root
        x: parent.width - width
        y: root.small ? figure.y : Math.round(figure.y + (figure.height - height) / 2)
        opacity: root.working && Speed.rate !== 1 ? 1 : 0
        enabled: opacity > 0
        glyph: "restart_alt"
        name: Translation.tr("Normal speed")
        onActivated: Speed.choose(1)
    }
    IrisScrubber {
        id: slider
        visible: root.working
        y: parent.height - height
        width: parent.width
        thickness: 6
        engagedThickness: 10
        knob: true
        fillColor: root.live
        trackColor: IrisStyle.trackOf(root.ink)
        value: Speed.rate - Speed.least
        Accessible.name: Translation.tr("Speed")
        onMoved: next => Speed.choose(Speed.least + next)
    }
    FaceText {
        visible: !root.working
        face: root
        y: head.height
        width: parent.width
        height: parent.height - head.height
        text: Speed.line
        color: Speed.problem.length > 0 ? root.danger : root.inkSecondary
        size: 13
        wrapMode: Text.WordWrap
        maximumLineCount: 3
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
}
