pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import "../state"

// Minimal broken-line terminal box specifically tailored for iNiRVoice in ANSi mode.
Item {
    id: box

    property string title: ""
    property string status: ""
    property string footer: ""
    property bool focused: false
    property bool ground: false
    property color groundColor: VoiceStyle.surface
    property int padX: 10
    property int padY: 6
    default property alias body: slot.data

    readonly property int topInset: Math.max(12, Math.round((box.title || box.status ? 18 : 8) * VoiceStyle.density)) + box.padY
    readonly property int bottomInset: Math.max(8, Math.round((box.footer ? 16 : 6) * VoiceStyle.density)) + box.padY
    readonly property color ruleColor: box.focused ? VoiceStyle.accent : VoiceStyle.border

    Rectangle {
        visible: box.ground
        anchors.fill: parent
        anchors.margins: 1
        color: box.groundColor
    }

    // Crisp 1px perimeter with cut-outs behind header/footer text
    Rectangle {
        anchors.fill: parent
        color: "transparent"
        border.width: 1
        border.color: box.ruleColor
    }

    // Left title badge breaking the top rule
    Rectangle {
        visible: box.title.length > 0
        x: 10
        y: -Math.round(height * 0.45)
        width: titleLbl.implicitWidth + 10
        height: titleLbl.implicitHeight + 2
        color: box.groundColor
        Text {
            id: titleLbl
            anchors.centerIn: parent
            text: VoiceStyle.say(box.title)
            textFormat: Text.PlainText
            color: box.focused ? VoiceStyle.accent : VoiceStyle.text
            font.family: VoiceStyle.fontMono
            font.pixelSize: VoiceStyle.typeCaption
            font.weight: Font.Bold
            renderType: Text.NativeRendering
        }
    }

    // Right status readout breaking the top rule
    Rectangle {
        visible: box.status.length > 0
        anchors.right: parent.right
        anchors.rightMargin: 10
        y: -Math.round(height * 0.45)
        width: statusLbl.implicitWidth + 10
        height: statusLbl.implicitHeight + 2
        color: box.groundColor
        Text {
            id: statusLbl
            anchors.centerIn: parent
            text: VoiceStyle.say(box.status)
            textFormat: Text.PlainText
            color: VoiceStyle.subtext
            font.family: VoiceStyle.fontMono
            font.pixelSize: VoiceStyle.typeCaption
            renderType: Text.NativeRendering
        }
    }

    // Bottom key-hints footer breaking the bottom rule
    Rectangle {
        visible: box.footer.length > 0
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: -Math.round(height * 0.45)
        width: footerLbl.implicitWidth + 12
        height: footerLbl.implicitHeight + 2
        color: box.groundColor
        Text {
            id: footerLbl
            anchors.centerIn: parent
            text: VoiceStyle.say(box.footer)
            textFormat: Text.PlainText
            color: VoiceStyle.muted
            font.family: VoiceStyle.fontMono
            font.pixelSize: VoiceStyle.typeCaption
            renderType: Text.NativeRendering
        }
    }

    Item {
        id: slot
        anchors {
            fill: parent
            leftMargin: box.padX + 2
            rightMargin: box.padX + 2
            topMargin: box.topInset
            bottomMargin: box.bottomInset
        }
    }
}
