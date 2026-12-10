pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style

Rectangle {
    id: root
    property bool audioOutExpanded: false
    property bool audioInExpanded: false

    implicitHeight: audCol.implicitHeight + 14
    color: ArawatoStyle.carbon
    border.width: 1
    border.color: ArawatoStyle.dim

    ColumnLayout {
        id: audCol
        anchors.fill: parent
        anchors.margins: 7
        spacing: 6

        Text {
            text: "┤ " + Translation.tr("AUDIO & VOLUMES") + " ├"
            color: ArawatoStyle.crimson
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textSmall
            font.bold: true
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 5
            Text { Layout.fillWidth: true; text: Translation.tr("Output: ") + Audio.friendlyDeviceName(Audio.sink); color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; elide: Text.ElideRight }
            MainMenuBtn { label: (Audio.sink?.audio?.muted ?? false) ? "[MUTE]" : Math.round(Audio.value * 100) + "%"; active: !(Audio.sink?.audio?.muted ?? false); onClicked: Audio.toggleMute() }
            MainMenuBtn { visible: Audio.outputDevices.length > 1; label: root.audioOutExpanded ? "[▲]" : "[▼]"; active: root.audioOutExpanded; onClicked: root.audioOutExpanded = !root.audioOutExpanded }
        }

        MainMenuSlider {
            Layout.fillWidth: true
            value: Audio.value
            maxVal: Audio.ceiling
            onMoved: val => Audio.setSinkVolume(val)
        }

        ColumnLayout {
            visible: root.audioOutExpanded
            Layout.fillWidth: true
            spacing: 3
            Repeater {
                model: Audio.outputDevices
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool isCur: modelData?.id === Audio.sink?.id || modelData?.id === Audio.defaultSink?.id
                    Layout.fillWidth: true
                    implicitHeight: 20
                    color: outMa.containsMouse ? ArawatoStyle.graphiteHover : ArawatoStyle.graphite
                    border.width: 1
                    border.color: isCur ? ArawatoStyle.crimson : ArawatoStyle.dim
                    Text { anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 6; verticalAlignment: Text.AlignVCenter; text: (isCur ? "▸ " : "  ") + Audio.friendlyDeviceName(modelData); color: isCur ? ArawatoStyle.crimson : ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; elide: Text.ElideRight }
                    MouseArea { id: outMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Audio.setDefaultSink(modelData); root.audioOutExpanded = false } }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 5
            Text { Layout.fillWidth: true; text: Translation.tr("Input:  ") + Audio.friendlyDeviceName(Audio.source); color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; elide: Text.ElideRight }
            MainMenuBtn { label: Audio.micMuted ? "[MIC:OFF]" : "[MIC:ON]"; active: !Audio.micMuted; onClicked: Audio.toggleMicMute() }
            MainMenuBtn { visible: Audio.inputDevices.length > 1; label: root.audioInExpanded ? "[▲]" : "[▼]"; active: root.audioInExpanded; onClicked: root.audioInExpanded = !root.audioInExpanded }
        }

        ColumnLayout {
            visible: root.audioInExpanded
            Layout.fillWidth: true
            spacing: 3
            Repeater {
                model: Audio.inputDevices
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool isCur: modelData?.id === Audio.source?.id
                    Layout.fillWidth: true
                    implicitHeight: 20
                    color: inMa.containsMouse ? ArawatoStyle.graphiteHover : ArawatoStyle.graphite
                    border.width: 1
                    border.color: isCur ? ArawatoStyle.crimson : ArawatoStyle.dim
                    Text { anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 6; verticalAlignment: Text.AlignVCenter; text: (isCur ? "▸ " : "  ") + Audio.friendlyDeviceName(modelData); color: isCur ? ArawatoStyle.crimson : ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; elide: Text.ElideRight }
                    MouseArea { id: inMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Audio.setDefaultSource(modelData); root.audioInExpanded = false } }
                }
            }
        }
    }
}
