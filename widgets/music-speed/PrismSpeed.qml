pragma ComponentBehavior: Bound

// The desktop card in Prism (the widget design "Prism" of iRiS): the app on the flap, the speed and what it does to the
// song in the pane, the slider on the foot. The light passes whole only while the speed is changed. Small drops the song.
import QtQuick
import qs.services
import qs.modules.iris.style
import qs.modules.iris.components
import qs.modules.iris.widgets
import qs.modules.iris.widgets.prism

PrismFolder {
    id: root

    readonly property bool working: Speed.usable && Speed.problem.length === 0

    tabGlyph: "speed"
    tabText: Translation.tr("Speed")
    flapText: root.small || !root.working ? "" : Speed.app
    lightPass: root.working && Speed.rate !== 1 ? 1 : 0.55

    FaceFigure {
        id: figure
        face: root
        visible: root.working
        x: root.inset
        y: Math.round(root.paneMiddle - (height + (root.small ? words.height : 0)) / 2)
        text: Speed.percent(Speed.rate)
        size: root.small ? 40 : 52
    }
    Column {
        id: words
        visible: root.working
        x: root.small ? root.inset : figure.x + figure.width + root.dp(14)
        y: root.small ? figure.y + figure.height - root.dp(2) : Math.round(root.paneMiddle - height / 2)
        width: (root.small ? root.width - root.inset : back.x - root.dp(8)) - x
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
        x: root.width - root.inset - width
        y: Math.round(figure.y + (figure.height - height) / 2)
        opacity: root.working && Speed.rate !== 1 ? 1 : 0
        enabled: opacity > 0
        glyph: "restart_alt"
        name: Translation.tr("Normal speed")
        onActivated: Speed.choose(1)
    }
    IrisScrubber {
        visible: root.working
        x: root.inset
        y: Math.round(root.footTop + (root.footHeight - height) / 2)
        width: root.innerWidth
        thickness: 6
        engagedThickness: 10
        knob: true
        fillColor: root.shelf
        trackColor: IrisStyle.trackOf(root.ink)
        value: Speed.rate - Speed.least
        Accessible.name: Translation.tr("Speed")
        onMoved: next => Speed.choose(Speed.least + next)
    }
    FaceText {
        visible: !root.working
        face: root
        x: root.inset
        y: root.paneTop
        width: root.innerWidth
        height: root.footBottom - root.paneTop
        text: Speed.line
        color: Speed.problem.length > 0 ? root.danger : root.inkSecondary
        size: 13
        wrapMode: Text.WordWrap
        maximumLineCount: 3
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
}
