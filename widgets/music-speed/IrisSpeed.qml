pragma ComponentBehavior: Bound

// The iRiS Island's line: the slider and the speed. A tap on the speed goes back to normal.
import QtQuick
import qs.services
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components

Item {
    id: root

    property string irisSlot: ""
    property var targetScreen

    implicitWidth: row.implicitWidth
    implicitHeight: Math.round(28 * IrisStyle.density)

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Math.round(8 * IrisStyle.density)

        MaterialSymbol {
            anchors.verticalCenter: parent.verticalCenter
            text: "speed"
            iconSize: Math.round(16 * IrisStyle.density)
            color: IrisStyle.textSecondary
        }
        IrisText {
            anchors.verticalCenter: parent.verticalCenter
            visible: !slider.visible
            role: IrisText.Meta
            text: Speed.line
        }
        IrisScrubber {
            id: slider
            anchors.verticalCenter: parent.verticalCenter
            visible: Speed.usable && Speed.problem.length === 0
            width: Math.round(140 * IrisStyle.density)
            knob: true
            fillColor: IrisStyle.text
            value: Speed.rate - Speed.least
            Accessible.name: Translation.tr("Speed")
            onSeekRequested: next => Speed.choose(Speed.least + next)
        }
        IrisText {
            anchors.verticalCenter: parent.verticalCenter
            visible: slider.visible
            role: IrisText.Metric
            font.pixelSize: IrisStyle.typeLabel
            text: Speed.percent(slider.dragValue >= 0 ? Speed.snap(Speed.least + slider.dragValue) : Speed.rate)
            Accessible.role: Accessible.Button
            Accessible.name: Translation.tr("Normal speed")
            TapHandler { onTapped: Speed.choose(1) }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
        }
    }
}
